create procedure stage.sp_auto_OEModify  
        (  
        @intMapJobsID as int, 
	@varSchedDate as varchar(15),
	@varSchedTime as varchar(15),
	@intOETestMode as int = 1,
	@intOENextYearMode as int = 1,
	@varTestJobPrefix as varchar(100) = '[TEST OE] ',
	@varOEFileNamePrefix as varchar(100) = 'TEST_OE_',
	@varFunctionsOn as varchar(100) = '2,4',
	@varFunctionsOff as varchar(100) = '17',
	@intOrigTestMode as int = 0,
	@intOrigNextYearMode as int = 0,
	@intPrintSQLOnly as int = 0
        )  

AS  

/******************************************************************
Purpose :	This Proc will alter a job in MAPPER to test for OE as well as schedule the test job and restore the job to
		its previous state once the TEST job completes.

		Updated Mapper Job steps include:
		
		1.	Job Name (Prefixed with @varOEFileNamePrefix parameter)
		2.	Email, OFF/ON
		3.	FileCreator (All FileNamePrefix fields have prefixed @varOEFileNamePrefix parameter)
		4.	TestMode/NextYearMode as specified by @intOETestMode,@intOENextYearMode and restored as
			specified by @intOrigTestMode,@intOrigNextYearMode
		5.	Job Queue - Scheduled as specified by @varSchedDate, @varSchedTime
		6.	Business Rule - Added step which restores job to original state once the job completes
		7.	Process Order - Adds step calling new business rule to restore job on process order #89

Inputs  :   	intMapJobsID 			- Job to run OE Test
		varSchedDate			- Date to schedule TEST OE Job ('mm/dd/yyyyy')
		varSchedTime			- Time to schedule TEST OE Job ('hh:mm:ss')
		intOETestMode			- OE Test Mode (Default = 1)
		intOENextYearMode 		- OE NY Mode (Default = 1)
		varTestJobPrefix		- Job Name Prefix (Default = [TEST OE])
		varOEFileNamePrefix 		- File Name Prefix (Default = TEST_OE_)
		varFunctionsOn			- String listing all function to turn on (Default = '2,4')
		varFunctionsOff 		- String listing all functions to turn off (Default = '17')
		intOrigTestMode 		- Value to restore TestMode flag once completed (Default = 0)
		intOrigNextYearMode 		- Value to restore NYMode flag once completed (Default = 0)
		intPrintSQLOnly 		- Set to 1 for Printing SQL only, Set to 0 to execute normally (Default = 0)
		
Returns :  	None

Authors	:	Richard W Collins		11/24/2004

History:	Richard W Collins		11/24/2004		Created

		
Notes:		

Sample:

DECLARE		@intJobsID		int
DECLARE 	@varSchedDate 		varchar(30)
DECLARE 	@varSchedTime 		varchar(30)
SET		@intJobsID 		= 471
SET		@varSchedDate 		= 'mm/dd/yyyy'
SET		@varSchedTime 		= 'hh:mm:ss'

EXEC 	sp_auto_OEModify @intJobsID, @varSchedDate,@varSchedTime
*******************************************************************/

-- Passed parameters 
/*
DECLARE @intMapJobsID int
DECLARE @intOETestMode as int
DECLARE @intOENextYearMode as int

DECLARE @varTestJobPrefix as varchar(100)
DECLARE @varOEFileNamePrefix as varchar(1000)

DECLARE @varFunctionsOn as varchar(1000)
DECLARE @varFunctionsOff as varchar(1000)

DECLARE @intOrigNextYearMode as int
DECLARE @intOrigTestMode as int

DECLARE @varSchedDate as varchar(100)
DECLARE @varSchedTime as varchar(100)


SET 	@intMapJobsID = 463

SET	@varSchedDate = 'xx/xx/xx'
SET	@varSchedTime = 'xx:xx:xx'

SET	@intOETestMode = 1
SET	@intOENextYearMode = 1

SET 	@varTestJobPrefix = '[TEST OE]'
SET 	@varOEFileNamePrefix = 'TEST_OE_'

SET 	@varFunctionsOn = '2,4'
SET 	@varFunctionsOff  = '17'

SET	@intOrigTestMode = 0
SET	@intOrigNextYearMode = 0

*/


DECLARE @varOrigJobName as varchar(1000)
DECLARE @varOEJobName as varchar(1000)

DECLARE	@intError as int
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50) 

DECLARE @intOEFileNamePrefixLength as int
DECLARE @varProcessOrderStepsOff as varchar(1000)
DECLARE	@intNextBRID as int
DECLARE @varWhereMapJobID as varchar(5000)
DECLARE @varMapJobsID as varchar(100)

DECLARE @intEmployersID as int
DECLARE @varOERuleNameEnd as varchar(100)

DECLARE @intMaxJobNameLength int
DECLARE @SQL varchar(5000)

--Constants
SET 	@intMaxJobNameLength = 50
SET	@varOERuleNameEnd = 'OE End'


-- Job Name / EmployerID
Select 	@varOrigJobName = (Select JobName from mapJobs Where mapJobsID = @intMapJobsID)
Select 	@intEmployersID = (Select mapEmployersID from mapJobs Where mapJobsID = @intMapJobsID)
SET	@varOEJobName = LEFT(@varTestJobPrefix + ' ' + @varOrigJobName, @intMaxJobNameLength)
SET 	@varMapJobsID = LTrim(RTrim(Cast(@intMapJobsID as varchar(100))))

Set @intOEFileNamePrefixLength = Len(@varOEFileNamePrefix)

-- Check to see if JobName is TOO Long
IF(Len(@varOrigJobName) + Len(@varTestJobPrefix) > 50)
BEGIN
	PRINT 'New Job Name is too long.  Job Name and [TEST] Prefix must be less than 50 Characters'
	GOTO EXITOEJOBMOD
END

-- Build Update String
-- to modify job for OE
Set @SQL = 'UPDATE	mapJobs
SET	JobName = ''' + @varOEJobName + '''
FROM	mapJobs
WHERE	mapJobsID = ' + @varMapJobsID + '

UPDATE	mapJobsPrefs
SET	TestMode = ' + Cast(@intOETestMode as varchar(20)) + ',
	NextYearMode = ' + Cast(@intOENextYearMode as varchar(20)) + '
FROM	mapJobsPrefs
WHERE	mapJobsID = ' + @varMapJobsID + '

UPDATE	mapJobsEmailTo
SET	Active = 0
FROM	mapJobsEmailTo	
WHERE	mapJobsID = ' + @varMapJobsID + '

UPDATE	mapFileCreator
SET	FileNamePrefix = ''' + @varOEFileNamePrefix + ''' + FileNamePrefix 
FROM	mapFileCreator	
WHERE	mapJobsID = ' + @varMapJobsID + '

UPDATE	mapProcessOrder
SET	ActiveProcess = 1
WHERE	mapJobsID = ' + @varMapJobsID + '
AND	mapFunctionsID in (' + @varFunctionsOn + ')

UPDATE	mapProcessOrder
SET	ActiveProcess = 0
WHERE	mapJobsID = ' + @varMapJobsID + '
AND	mapFunctionsID in (' + @varFunctionsOff + ')

'

-- Execute Job modification
if(@intPrintSQLOnly = 0)
	BEGIN
		EXEC (@SQL)
	END
ELSE
	BEGIN
		Print 'Job Modification script:'
		Print (@SQL)
	END

-- Get next Business RuleID
Select 	@intNextBRID = (Select max(mapBusinessRulesID) + 1 from mapBusinessRules)

-- Create SQL string to reverse job modification
Set @SQL = 'UPDATE	mapJobs
SET	JobName = ''' + @varOrigJobName + '''
FROM	mapJobs
WHERE	mapJobsID = ' + @varMapJobsID + '

UPDATE	mapJobsPrefs
SET	TestMode = ' + Cast(@intOrigTestMode as varchar(20)) + ',
	NextYearMode = ' + Cast(@intOrigNextYearMode as varchar(20)) + '
FROM	mapJobsPrefs
WHERE	mapJobsID = ' + @varMapJobsID + '

UPDATE	mapJobsEmailTo
SET	Active = 1
FROM	mapJobsEmailTo	
WHERE	mapJobsID = ' + @varMapJobsID + '

UPDATE	mapFileCreator
SET	FileNamePrefix = Right(FileNamePrefix, Len(FileNamePrefix) - ' + Cast(@intOEFileNamePrefixLength as varchar(100)) + ')
FROM	mapFileCreator	
WHERE	mapJobsID = ' + @varMapJobsID + '

UPDATE	mapProcessOrder
SET	ActiveProcess = 1
WHERE	mapJobsID = ' + @varMapJobsID + '
AND	mapFunctionsID in (' + @varFunctionsOff + ')

DELETE 
FROM	mapProcessOrder
WHERE	mapJobsID = ' + @varMapJobsID + '
AND	ProcessOrder = 89

DELETE 	
FROM	mapBusinessRules
WHERE	mapJobsID = ' + @varMapJobsID + '
AND	mapBusinessRulesID = ' + cast(@intNextBRID as varchar) + '

'


if(@intPrintSQLOnly = 0)
	BEGIN
		-- Get next Business RuleID
		Select 	@intNextBRID = (Select max(mapBusinessRulesID) + 1 from mapBusinessRules)
		
		-- Insert Business rule to undo OE changes to Job
		Insert Into mapBusinessRules (mapBusinessRulesID,mapEmployersID, mapJobsID, RuleName, mapSysProcessTypesID, SQLorSP,SystemRule,Active)
		Values (@intNextBRID,@intEmployersID,@varMapJobsID,@varOERuleNameEnd,2,@SQL,0,1)

		-- Add process order step to execute OE reverse mod business rule
		Insert Into mapProcessOrder (mapEmployersID,mapJobsID,ProcessOrder,mapFunctionsID,UsesMapFileLoadLogID, TableName, TableFieldName, Value, ProcessDescription,ActiveProcess,WebActive)
		Values (@intEmployersID,@varMapJobsID,89,2,0,NULL,NULL,@intNextBRID,@varOERuleNameEnd,1,1)
		
		-- Schedule Job to be run at specified time
		Insert Into mapJobsQueue (mapEmployersID,mapJobsID,ScheduledDate,ScheduledTime,mapJobsFrequencyTypeID, Status, Reschedule,TablesID)
		Values (@intEmployersID,@varMapJobsID,@varSchedDate,@varSchedTime,10,1,0,NULL)
	END
ELSE
	BEGIN
		Print 'Job Restoree Modification script:'
		Print (@SQL)
	END

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  
  GOTO ERRORHANDLER  
 END  

EXITOEJOBMOD:

RETURN  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error Executing the OE Job Modification script'  
    
   END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN

go
dba.stagetodbo
go
