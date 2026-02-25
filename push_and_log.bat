@echo off
git init > git_out.txt 2>&1
git add . >> git_out.txt 2>&1
git commit -m "Enhance GlowCycle: Personalized dashboard, mood tracker, smart guidance, and multi-step profile setup" >> git_out.txt 2>&1
git remote add origin https://github.com/kiruthika3811/GlowCycle.git >> git_out.txt 2>&1
git push -u origin main >> git_out.txt 2>&1
git push -u origin master >> git_out.txt 2>&1
