# SPDX-License-Identifier: GPL-2.0
# Some of the tools (perf) use same make variables
# as in kernel build.
export srctree=
export objtree=

include scripts/Makefile.include

help:
	@echo 'Possible targets:'
	@echo ''
	@echo '  cgroup                 - cgroup tools'
	@echo '  cpupower               - a tool for all things x86 CPU power'
	@echo '  gpio                   - GPIO tools'
	@echo '  iio                    - IIO tools'
	@echo '  leds                   - LEDs  tools'
	@echo '  liblockdep             - user-space wrapper for kernel locking-validator'
	@echo '  net                    - misc networking tools'
	@echo '  perf                   - Linux performance measurement and analysis tool'
	@echo '  selftests              - various kernel selftests'
	@echo '  spi                    - spi tools'
	@echo '  tmon                   - thermal monitoring and tuning tool'
	@echo '  usb                    - USB testing tools'
	@echo '  vm                     - misc vm tools'
	@echo ''
	@echo 'You can do:'
	@echo ' $$ make -C tools/ <tool>_install'
	@echo ''
	@echo '  from the kernel command line to build and install one of'
	@echo '  the tools above'
	@echo ''
	@echo '  $$ make tools/all'
	@echo ''
	@echo '  builds all tools.'
	@echo ''
	@echo '  $$ make tools/install'
	@echo ''
	@echo '  installs all tools.'
	@echo ''
	@echo 'Cleaning targets:'
	@echo ''
	@echo '  all of the above with the "_clean" string appended cleans'
	@echo '    the respective build directory.'
	@echo '  clean: a summary clean target to clean _all_ folders'

cpupower: FORCE
	$(call descend,power/$@)

cgroup spi usb vm net iio gpio leds: FORCE
	$(call descend,$@)

liblockdep: FORCE
	$(call descend,lib/lockdep)

libapi: FORCE
	$(call descend,lib/api)

# The perf build does not follow the descend function setup,
# invoking it via it's own make rule.
PERF_O   = $(if $(O),$(O)/tools/perf,)

perf: FORCE
	$(Q)mkdir -p $(PERF_O) .
	$(Q)$(MAKE) --no-print-directory -C perf O=$(PERF_O) subdir=

selftests: FORCE
	$(call descend,testing/$@)

tmon: FORCE
	$(call descend,thermal/$@)

all: cgroup cpupower gpio liblockdep \
		perf selftests spi usb \
		vm net \
		tmon iio

cpupower_install:
	$(call descend,power/$(@:_install=),install)

cgroup_install gpio_install iio_install perf_install spi_install usb_install vm_install net_install:
	$(call descend,$(@:_install=),install)

liblockdep_install:
	$(call descend,lib/lockdep,install)

selftests_install:
	$(call descend,testing/$(@:_install=),install)

tmon_install:
	$(call descend,thermal/$(@:_install=),install)

install: cgroup_install cpupower_install gpio_install \
		iio_install liblockdep_install \
		perf_install selftests_install usb_install \
		vm_install net_install \
		tmon_install

cpupower_clean:
	$(call descend,power/cpupower,clean)

cgroup_clean spi_clean usb_clean vm_clean net_clean iio_clean gpio_clean leds_clean:
	$(call descend,$(@:_clean=),clean)

liblockdep_clean:
	$(call descend,lib/lockdep,clean)

libapi_clean:
	$(call descend,lib/api,clean)

libbpf_clean:
	$(call descend,lib/bpf,clean)

libsubcmd_clean:
	$(call descend,lib/subcmd,clean)

perf_clean:
	$(Q)mkdir -p $(PERF_O) .
	$(Q)$(MAKE) --no-print-directory -C perf O=$(PERF_O) subdir= clean

selftests_clean:
	$(call descend,testing/$(@:_clean=),clean)

tmon_clean:
	$(call descend,thermal/tmon,clean)

build_clean:
	$(call descend,build,clean)

clean: cgroup_clean cpupower_clean \
		perf_clean selftests_clean spi_clean usb_clean \
		vm_clean net_clean iio_clean tmon_clean \
		build_clean libbpf_clean libsubcmd_clean liblockdep_clean \
		gpio_clean leds_clean

.PHONY: FORCE
