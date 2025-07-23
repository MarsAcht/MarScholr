var test = function(){
sendMessageToPdfTeX({
    'command': "FS_createDataFile",
    'arguments': ['/', 'input.tex',
` \\documentclass[12pt]{article}\n
\\usepackage{amsmath}\n
\\usepackage{graphicx}\n

\\title{\\TeX live.js}
\\begin{document}
I'm a proud $x^2$
\\end{document} `, true ,true],
});

sendMessageToPdfTeX({
    'msg_id': 2,
    'command': "run",
    'arguments': ['-interaction=nonstopmode', '-output-format', 'pdf', 'input.tex'],
});
}
