| Offset | Name | Access | Reset | Meaning |
|---|---|---|---|---|
| 0x000 | CTRL | W | 0x00000000 | Bit0 START (self-clearing, ignored while busy). Bit1 SRESET (self-clearing, wins over START). Reads return 0. |
| 0x004 | STATUS | R | 0x00000000 | Bit0 BUSY. Bit1 DONE (set at end of block, cleared by the next accepted START). Bit2 ERROR (sticky: START while BUSY; cleared by SRESET or next accepted START). |
| 0x008 | N_SAMPLES | RW | 0x00000100 | Block length 1 to 256, low 9 bits used. A write of 0 or above 256 is ignored. Writes ignored while BUSY. |
| 0x00C | ID | R | 0x46495201 | Constant 0x46495201 = 'F','I','R', version 0x01. |
| 0x010 to 0x04C | COEF[0..15] | RW | 0x00000000 | h[k], k=0..15, one per word at 0x010+4k. Low 16 bits used (Q1.15), read back sign-extended to 32 bits. Writes ignored while BUSY. |
| 0x050 | CYCLES | R | 0x00000000 | Clock cycles BUSY was high for the last block. Cleared by SRESET. |
| 0x400 to 0x7FC | IN_BUF[0..255] | W | 0x00000000 | x[n] at 0x400+4n. Low 16 bits used, upper bits and WSTRB[3:2] ignored. Reads return 0. Writes ignored while BUSY. |
| 0x800 to 0xBFC | OUT_BUF[0..255] | R | 0x00000000 | y[n] at 0x800+4n, sign-extended to 32 bits. Writes ignored. Contents of entries n >= N_SAMPLES are undefined. |
