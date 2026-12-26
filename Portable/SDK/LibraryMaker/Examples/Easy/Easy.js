/*
 * 'Easy' library code
 *
 * Self explanatory example to build a new user library for SpiderBasic
 *
 * Library rules:
 * - All SpiderBasic function needs to be prefixed by 'spider_'
 * - If you need private variables for your library, you can use a scope: spider.yourlibraryname
 * - If a function returns a number, 'null' or 'undefined' return is not allowed. The function must always return a number even for it's default case
 * - If a function returns a string, 'null' or 'undefined' return is not allowed. The function must always return a string even for it's default case
 * - A function parameter is always strongly typed according to the type set in the .desc file. It can never be 'null', 'undefined' etc.
 *  
 * To compiler the lib (Windows):
 * "%SPIDERBASIC_HOME%/SDK/LibraryMaker/LibraryMaker.exe" /NOLOG /TO %SPIDERBASIC_HOME%/Libraries/
 */

/* Our private scope where we can define objects which will be shared between the function lib
 */
spider.easy = {
  currentEasyNumer: 0,
};


function spider_Easy42()
{
  return 42;
}


function spider_EasyPI()
{
  return Math.PI;
}


function spider_EasyString()
{
  return "Hello world";
}


function spider_EasyConcatString(text)
{
  if (text != "") // Only great if we pass a none empty string
  {
    return "Hello " + text + " !";
  }
  
  return "";
}


function spider_EasyAdd(number1, number2)
{
  return number1 + number2; // number1 and number2 are granted to be numbers, never 'undefined', 'null', 'bool' or 'string' etc.
}


function spider_EasyIncrease()
{
  spider.easy.currentEasyNumer++; // Use private object for persistant value
  return spider.easy.currentEasyNumer;
}


function spider_EasyAddOptional(number1, number2, number3, number4)
{
  if (typeof number2 === "undefined") number2 = 0; // optional parameter
  if (typeof number3 === "undefined") number3 = 0; // optional parameter
  if (typeof number4 === "undefined") number4 = 0; // optional parameter

  return number1 + number2 + number3 + number4;
}


//
// Array object:
//  array.array: javascript array containing the data
//  array.type: type of the array (#PB_Long, #PB_String, #PB_Double)
//  array.nbDimensions = nb of dimension in the array
//  array.dimensions: array of array for each dimension
//  array.structure: associated structure (if any)
//
function spider_EasyFillArray(array)
{
  if (array.nbDimensions == 1) // Only support array with one dimension
  {
    var array;
    
    for (var i = 0 ; i < array.array.length; i++)
    {
      array.array[i] = (Math.random() * 100) | 0; // generate an integer number between 0 and 100
    }
  }
}
