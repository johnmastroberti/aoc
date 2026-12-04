with open("input/day1.txt") as file:
    contents = file.read()

nums = [int(s) for s in contents.split('\n')[:-1]]

counts = {}
for x in nums:
    if x in counts:
        counts[x] = counts[x] + 1
    else:
        counts[x] = 1

counts_flat = [*counts.items()]
counts_flat.sort(key=lambda p: p[1], reverse=True)
print(counts_flat[0][0] * counts_flat[1][0] * counts_flat[2][0])


print(counts_flat[-1][0] * counts_flat[-2][0] * counts_flat[-3][0])
