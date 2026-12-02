/*
This is a short program that lets me get a better idea of how to access LWH2F from the Linux on the ARM HPS.
I will be expanding this further in the next steps to read and write to the HPS-to-FPGA bridge, but for now I just want to make sure I can read the ID_VERSION register.
*/


//--------------------------------------Imports--------------------------------------
#include <cerrno>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fcntl.h>
#include <sys/mman.h>
#include <unistd.h>


//--------------------------------------Constants--------------------------------------

constexpr uintptr_t LWH2F_BASE = 0xFF200000ULL;
constexpr size_t    LWH2F_SPAN = 0x00001000ULL;  // 4 KB page
constexpr uintptr_t ID_VERSION_OFFSET = 0x00ULL; //offset


//--------------------------------------Main Function--------------------------------------

int main() {
    //open /dev/mem,  check for errors
    int fd = open("/dev/mem", O_RDWR | O_SYNC);
    if (fd < 0) {
        std::perror("open(/dev/mem) failed (run as root or check permissions)");
        return 1;
    }


    //map LWH2F base address into our process's address space, check for errors
    void* map_base = mmap(
        nullptr,
        LWH2F_SPAN,
        PROT_READ | PROT_WRITE,
        MAP_SHARED,
        fd,
        static_cast<off_t>(LWH2F_BASE)
    );
    if (map_base == MAP_FAILED) {
        std::perror("mmap failed");
        close(fd);
        return 1;
    }

    //read the ID_VERSION register
    volatile auto* regs = static_cast<volatile uint32_t*>(map_base); 
    uint32_t id_version = regs[ID_VERSION_OFFSET / sizeof(uint32_t)];


    //print it all out
    std::printf("LWH2F base:  0x%08X\n", static_cast<unsigned>(LWH2F_BASE));
    std::printf("ID_VERSION:  0x%08X (%u)\n",
                static_cast<unsigned>(id_version),
                static_cast<unsigned>(id_version));

    //unmap and close
    if (munmap(map_base, LWH2F_SPAN) != 0) {
        std::perror("munmap failed");
    }
    close(fd);
    return 0;
}