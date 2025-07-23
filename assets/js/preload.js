var lines = std.loadFile('texlive.lst').split('\n');

FS = g;
for(var i in lines) {
    let pos = lines[i].lastIndexOf('/');
    let filename = lines[i].slice(pos+1);
    let path = lines[i].slice(0, pos);
    let parent = '/';
    let local_parent_url = 'texlive';
    if(filename === '.')
          sendMessage({
              'command': 'FS_createPath',
              'arguments': ['/', parent+path,  true ,true]
          });
      else
        if(filename.length > 0)
          FS.writeFile(path+'/'+filename,std.loadFile(local_parent_url+path+'/'+filename,{"binary":true}),{encoding:'binary'})
}
