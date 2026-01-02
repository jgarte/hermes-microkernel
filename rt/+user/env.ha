use format::elf;

export let argc: size = @undefined;
export let argv: *[*]*u8 = @undefined;
export let envp: *[*]nullable *u8 = @undefined;
export let auxv: *[*]elf::auxv64 = @undefined;
