use uapi;

export let bootinfo: *uapi::bootinfo = @undefined;

export fn start(bi: *uapi::bootinfo) never = {
	bootinfo = bi;

	for (true) void;
};
