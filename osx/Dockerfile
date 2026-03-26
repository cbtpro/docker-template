FROM sickcodes/docker-osx:latest

# 环境变量可以在这里预设（可被 docker run 覆盖）
ENV GENERATE_UNIQUE=true \
  CPU='Haswell-noTSX' \
  CPUID_FLAGS='kvm=on,vendor=GenuineIntel,+invtsc,vmware-cpuid-freq=on' \
  MASTER_PLIST_URL='https://raw.githubusercontent.com/sickcodes/osx-serial-generator/master/config-custom-sonoma.plist' \
  SHORTNAME=sequoia
