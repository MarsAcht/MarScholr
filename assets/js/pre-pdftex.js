// this is what I wrote that should be before the whole of pdftex-worker.js
var self = this;
// self.postMessage = function () {  };
postMessage = function (data){
    console.log(data);
};

var XMLHttpRequest= function(){
    var self = this;
    // console.log("hah");
    self.method = 'GET';
    self.if_async = true;
    self.open = function(method,url, if_async){
       /* method is always GET in the worker
       url is /texmf-config/. alike
        */
      self.method = method;
        self.url = url;
        self.if_async = if_async;
        console.log("xhr to " + url + "with async " + if_async + "openned");
    };
    self.responseType = "arraybuffer";
    /* default to arraybuffer*/
    self.send =async function (body){
      console.log("entered send")
        if (self.if_async){
            console.log(self.method + " xhr to " + self.url + "with async " + self.if_async + "sent");
            readFileAtURL(self.url,self.responseType).then((data)=>{
              self.response=data;
              self.status = 200;
                self.onload();
            });
        } else {
            console.log(self.method +" xhr to " + self.url + "with async " + self.if_async + "sent");
            await readFileAtURL(self.url,self.responseType).then((data)=>{
              self.response=data;
              self.status = 200;
              self.onload(data);});
        };
    };
};

// now, readFileatURL. This bit I'll do in dart
// and in here, do by hand
// promises = [];
// readFileAtURL = function(url,responseType){
//   console.log("read() called")
//     var rs = null;
//     var p = new Promise((resolve)=>{rs = resolve;}).then((data)=>{return data});
//   var msg = {resolve: rs,
//              path: url};
//     var msg_id = promises.push(msg)-1;
//     return p;
// }
// read = readFileAtURL
// What I wrote is above this line (linfeng)
//

sendMessageToPdfTeX = function (data){
  // a simple wrapper around onmessage
  // because Worker API's onmessage expects argument to have a data field that contains data
  if ('object' === typeof(data)) {
    if (data.data == null)
      data = {"data":JSON.stringify(data)};
    else
      data = data;
    }
  onmessage(data);
}
