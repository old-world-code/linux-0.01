#include "syscall.h"
#include <fcntl.h>

struct dir_entry {
	unsigned short inode;
	char name[14];
};

static int read_file(int fd, void *buffer, int size)
{
	return system_call(__NR_read, fd, (long) buffer, size);
}

static void write_output(const char *buffer, int size)
{
	int written;

	while (size > 0) {
		written = system_call(__NR_write, STDOUT_FILENO, (long) buffer, size);
		if (written <= 0)
			return;
		buffer += written;
		size -= written;
	}
}

static void print(const char *string)
{
	const char *end = string;

	while (*end)
		end++;
	write_output(string, end - string);
}

static int same(const char *left, const char *right)
{
	while (*left && *left == *right) {
		left++;
		right++;
	}
	return *left == *right;
}

static int open_path(const char *path, int type)
{
	struct stat info;
	int fd = system_call(__NR_open, (long) path, O_RDONLY, 0);

	if (fd >= 0) {
		if (system_call(__NR_fstat, fd, (long) &info, 0) == 0 &&
		    (info.st_mode & S_IFMT) == type)
			return fd;
		system_call(__NR_close, fd, 0, 0);
	}
	print("Cannot read ");
	print(path);
	print("\n");
	return -1;
}

static void list_directory(const char *path)
{
	struct dir_entry entry;
	unsigned int length;
	int fd = open_path(path, S_IFDIR);

	if (fd < 0)
		return;
	while (read_file(fd, &entry, sizeof entry) == sizeof entry) {
		if (!entry.inode)
			continue;
		for (length = 0; length < sizeof entry.name && entry.name[length]; length++)
			;
		write_output(entry.name, length);
		print("\n");
	}
	system_call(__NR_close, fd, 0, 0);
}

static void cat_file(const char *path)
{
	char buffer[256];
	int count, fd = open_path(path, S_IFREG);

	if (fd < 0)
		return;
	while ((count = read_file(fd, buffer, sizeof buffer)) > 0)
		write_output(buffer, count);
	system_call(__NR_close, fd, 0, 0);
}

static int read_line(char *line, unsigned int size)
{
	char character;
	unsigned int length = 0;
	int count, overflow = 0;

	while ((count = read_file(STDIN_FILENO, &character, 1)) > 0 &&
	       character != '\n') {
		if (length < size - 1)
			line[length++] = character;
		else
			overflow = 1;
	}
	line[length] = '\0';
	if (overflow) {
		print("Line too long\n");
		line[0] = '\0';
	}
	return count > 0 || length > 0;
}

static int space(char character)
{
	return character == ' ' || character == '\t';
}

void _start(void) __attribute__((section(".text.start")));

void _start(void)
{
	char line[128], *command, *argument;
	struct utsname name;

	print("Linux 0.01 shell. Type help for commands.\n");
	for (;;) {
		print("# ");
		if (!read_line(line, sizeof line))
			break;
		command = line;
		while (space(*command))
			command++;
		argument = command;
		while (*argument && !space(*argument))
			argument++;
		if (*argument)
			*argument++ = '\0';
		while (space(*argument))
			argument++;
		if (!*command)
			continue;
		if (same(command, "help"))
			print("help  echo [TEXT]  ls [DIR]  cat FILE  uname  sync  exit\n");
		else if (same(command, "echo")) {
			print(argument);
			print("\n");
		} else if (same(command, "ls"))
			list_directory(*argument ? argument : "/");
		else if (same(command, "cat"))
			cat_file(argument);
		else if (same(command, "uname")) {
			if (system_call(__NR_uname, (long) &name, 0, 0) == 0) {
				print(name.sysname);
				print("\n");
			}
		} else if (same(command, "sync"))
			system_call(__NR_sync, 0, 0, 0);
		else if (same(command, "exit"))
			break;
		else
			print("Unknown command\n");
	}
	system_call(__NR_exit, 0, 0, 0);
	__builtin_unreachable();
}
