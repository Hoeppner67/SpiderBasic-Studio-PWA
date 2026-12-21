/*
 * 'Person' library code
 *
 * Self explanatory example to build a new user library for SpiderBasic with regular object management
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

// Init function called at the very start of the SpiderBasic program
//
function spider_InitPerson() 
{
}


// Needs to be defined before the spider.object() creation
function spider_FreePerson(personId) { "use strict";
    
  var person;
  
  if (personId == -1) // Always supports #PB_All to destroy all objects at once
  {
    spider.person.objects.CleanAll();
  }
  else if ((person = spider.person.objects.Get(personId)))
  {
    // Do any cleanup necessary here and then remove the object from SpiderBasic internal lib
    
    spider.person.objects.Remove(personId);
  }
}


spider.person = {

  objects : new spider.object(spider_FreePerson) // Here we create the object pool and pass the FreePerson as clean callback
};


function spider_CreatePerson(personId, name) { "use strict";

  var person = spider.person.objects.Allocate(personId); // will handle #PB_Any and indexed number automatically

  // Here we got our person object, we can do whathever we want with it:
  person.name = name

  return person.resultId; // will automatically return the correct value (either #PB_Any value or directly the object
}


function spider_GetPersonName(personId) { "use strict";

  var person;

  if ((person = spider.person.objects.Get(personId)))
  {
    return person.name;
  }
  
  return "";
}


function spider_SetPersonName(personId, name) { "use strict";

  var person;

  if ((person = spider.person.objects.Get(personId)))
  {
    person.name = name;
  }
}


// Mandatory function in every lib to check if the object exists
//
function spider_IsPerson(personId) { "use strict";

  return spider.person.objects.Is(personId);
}
