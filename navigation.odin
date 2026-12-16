package typereader

import "core:io"
import "core:fmt"
import "core:terminal/ansi"
import "core:os"
import rcs "raw_console"

Navi :: enum {
	NONE,
	UP,
	DOWN,
	LEFT,
	RIGHT,
	SELECT,
	BACK,
}

navi_input :: proc(s: io.Stream) -> (Navi: Navi, ok: bool) {
	byte1, err1 := io.read_byte(s)
	if err1 != nil {
		fmt.eprintfln("Failed to read input. Error type: %v", err1)
		return .NONE, false
	}
	switch byte1 {
	case 0x1B:
		byte2, err2 := io.read_byte(s)
		if err2 != nil {
			fmt.eprintfln("Failed to read input. Error type: %v", err2)
			return .NONE, false
		}
		switch byte2 {
		case 0x9B:
			byte3, err3 :=io.read_byte(s)
			if err3 != nil {
				fmt.eprintfln("Failed to read input. Error type: %v", err3)
				return .NONE, false
			}
			switch byte3 {
			case 'A':
				return .UP, true
			case 'B':
				return .DOWN, true
			case 'D':
				return .LEFT, true
			case 'C':
				return .RIGHT, true
			}
		case:
				return .BACK, true
		}
	case 'k', 'w':
		return .UP, true
	case 'j', 's':
		return .DOWN, true
	case 'h', 'a':
		return .LEFT, true
	case 'l', 'd':
		return .RIGHT, true
	case '\n':
		return .SELECT, true
	case:
		return .NONE, true
	}
	return .NONE, true
}


menu :: proc(instruction: string, options: [dynamic]string) -> (selected: string, ok: bool) {
	rcs.enable_raw_mode()
	defer rcs.disable_raw_mode()
	cursor_buf : [ansi.CURSOR_SEQUENCE_BUF_MAX]u8
	
	fmt.print(ansi.clear_screen())
	fmt.print(ansi.move_cursor(cursor_buf[:], 1, 1))
	fmt.println(instruction)
	
	stream := os.to_stream(os.stdin)
	for option in options{
		fmt.printfln("[ ] %s\n  ", option)
	}
	fmt.print(ansi.move_cursor_up(cursor_buf[:], 2 * len(options)))
	fmt.print(ansi.move_cursor_forward(cursor_buf[:], 1)) 
	
	selection := 0
	for {
		input, _ := navi_input(stream)
		
		#partial switch input {
	case .UP:
		if selection > 0 {
			fmt.print(ansi.move_cursor_up(cursor_buf[:], 2))
			selection -= 1
		}
	case .DOWN:
		if selection < len(options) -1 {
			fmt.print(ansi.move_cursor_down(cursor_buf[:], 2))
			selection += 1
		}
	case .SELECT:
		return options[selection], true
	case .BACK:
		return "", false
		}
	}
}
