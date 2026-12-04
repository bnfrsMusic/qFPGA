

//--------------------------------------Imports--------------------------------------
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>


//--------------------------------------Constants--------------------------------------

constexpr off_t H2F_AXI_BASE = 0xC0000000;
constexpr off_t STATE_RAM_OFFSET = 0x00010000;
constexpr size_t STATE_RAM_BYTES = 8192;
constexpr size_t MAP_SPAN = STATE_RAM_OFFSET + STATE_RAM_BYTES;

//--------------------------------------Main Function--------------------------------------

int main() {
    //open /dev/mem and check for errors
    int fd = open("/dev/mem", O_RDWR | O_SYNC);
    if (fd < 0) {
        perror("open /dev/mem");
        return 1;
    }

    //map the H2F address range containing the state RAM
    void* map_base = mmap(nullptr, MAP_SPAN, PROT_READ | PROT_WRITE, MAP_SHARED, fd, H2F_AXI_BASE);
    if (map_base == MAP_FAILED) {
        perror("mmap");
        close(fd);
        return 1;
    }

    //Calculate the state RAM address within the mapped region
    auto* base_bytes = static_cast<volatile uint8_t*>(map_base);
    auto* state_ram = reinterpret_cast<volatile uint32_t*>(base_bytes + STATE_RAM_OFFSET);
    constexpr size_t num_words = STATE_RAM_BYTES / sizeof(uint32_t);

    //Write test values to the first 16 words of state RAM
    for (size_t i = 0; i < 16; ++i) {
        state_ram[i] = static_cast<uint32_t>(0x1000u + i);
    }

    // read back the test values and count any mismatches
    size_t errors = 0;
    for (size_t i = 0; i < 16; ++i) {
        uint32_t expected = static_cast<uint32_t>(0x1000u + i);
        uint32_t actual = state_ram[i];
        if (actual != expected) {
            std::printf("Mismatch at word %zu: expected 0x%08x, got 0x%08x\n", i, expected, actual);
            ++errors;
        }
    }

    //Check final 32-bit word of the 8192-byte RAM
    constexpr size_t last_idx = num_words - 1;
    state_ram[last_idx] = 0xDEADBEEFu;
    uint32_t last_read = state_ram[last_idx];
    if (last_read != 0xDEADBEEFu) {
        std::printf("Mismatch at last word %zu: expected 0xdeadbeef, got 0x%08x\n", last_idx, last_read);
        ++errors;
    }

    //Print test result
    std::printf("Step 2 state_ram test finished with %zu errors.\n", errors);

    // Unmap the memory region and close /dev/mem
    munmap(map_base, MAP_SPAN);
    close(fd);
    return errors == 0 ? 0 : 1;
}