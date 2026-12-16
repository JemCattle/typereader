#+feature dynamic-literals
package typereader

import "core:os"
import "core:fmt"
// import rcs "raw_console"
import "core:terminal/ansi"

main :: proc() {
	fmt.print(ansi.clear_screen())
	fmt.println(TYPEREADER_LOGO)
	
	rtxt : string
	rsave : text_save
	if len(os.args) > 1 {
		rtxt, rsave = load_text(os.args[1])
		// analyze_text(rtxt)
	}
	options := fmt.tprintf("%s\n\nSelect an option:\n", TYPEREADER_LOGO)
	main_options := [dynamic]string{"Texts", "Stats"}
	main_menu, _ := menu(options, [dynamic]string{"Texts", "Stats"})
	delete(main_options)
	switch main_menu {
	case "Texts":
		text_selection := text_list()
		text_selected, _ := menu("Select a text to type:\n",text_selection)
		delete(text_selection)
		txt, save := load_text(fmt.tprintf("texts/%s", text_selected))
		recorder : map[bigram]bigram_stats
		recorder = load_stats()
		typing(&recorder, txt, &save)
		save_stats(recorder)
	case "Stats":
		fmt.println("To be implemented")
	}
	
	
}

TYPEREADER_LOGO :: ```
  _______               _____                _           
 |__   __|             |  __ \              | |          
    | |_   _ _ __   ___| |__) |___  __ _  __| | ___ _ __ 
    | | | | | '_ \ / _ \  _  // _ \/ _` |/ _` |/ _ \ '__|
    | | |_| | |_) |  __/ | \ \  __/ (_| | (_| |  __/ |   
    |_|\__, | .__/ \___|_|  \_\___|\__,_|\__,_|\___|_|   
        __/ | |                                          
       |___/|_|                                          
```

text_list :: proc() -> [dynamic]string {
	file_list : [dynamic]string
	dir, dir_err := os.read_all_directory_by_path("texts/", context.allocator)
	if dir_err != nil {
		fmt.eprintfln("Failed to load text. Error type: %v", dir_err)
		return file_list
	}
	for file in dir {
		if file.type == os.File_Type.Regular {
			if file.name[len(file.name) - 4:] == ".txt" {
				append(&file_list, file.name)
			}
		}
	}
	return file_list
}
