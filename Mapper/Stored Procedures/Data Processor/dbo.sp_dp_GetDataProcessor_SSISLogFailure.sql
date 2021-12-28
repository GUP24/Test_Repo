CREATE PROCEDURE stage.sp_dp_GetDataProcessor_SSISLogFailure  
        (  
        	@intFileLoadLogID		as int,
        	@bitError				as bit OUTPUT,
        	@intMapDataMoverID		as int OUTPUT,
        	@varSSISPackageName		as varchar(255) OUTPUT
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : 	This Proc will return the logged failure to the DataProcessor Object 
			for any SSIS errors raised from the package
  
Inputs  :  	@intFileLoadLogID		-	the mapFileLoadLogID from the job	
    
Returns :   @bitError 				- 	Indicates failure logged to SSIS Logs in Mapper
			@intMapDataMoverID		-	mapDataMoverID where failure was logged
			@varSSISPackageName		-	SSISPackageName	where failure was logged
  
Authors : 	Richard W Collins  03/21/2008
  
History:   
  
Notes:    
  
Sample:  

DECLARE 	@bitError				bit
DECLARE 	@intMapDataMoverID		int
DECLARE 	@varSSISPackageName		varchar(255)
DECLARE 	@intFileLoadLogID		int

SET		@intFileLoadLogID = 19


EXEC	sp_dp_GetDataProcessor_SSISLogFailure @intFileLoadLogID, @bitError OUTPUT, @intMapDataMoverID OUTPUT, @varSSISPackageName OUTPUT

print @bitError
print @intMapDataMoverID
print @varSSISPackageName

*******************************************************************/  
  
DECLARE @intError     int  
DECLARE @varMessage     varchar(255)  
DECLARE @varSPName     varchar(50)  
 
/*  
   
	DECLARE 	@intJobType		int
	DECLARE 	@varKeyName		varchar(255)
	DECLARE 	@varKeyValue	varchar(255)

	SET			@intJobType		= 1
	SET			@varKeyName		= 'AlwaysRefreshMapperData'
  
*/  
  
SET NOCOUNT ON  

DECLARE @intErrorCount as int

IF(EXISTS(SELECT * FROM mapSSISLogs WHERE mapFileLoadID = @intFileLoadLogID))
BEGIN

	-- Populate KeyValue for all JobTypes with a given KeyName
	SELECT 	@intMapDataMoverID = mapDataMoverID,
			@varSSISPackageName = SSISJobName
	FROM    mapSSISLogs
	WHERE 	mapFileLoadID = @intFileLoadLogID


	SET 	@bitError = 1
END
ELSE
BEGIN

	SET 	@bitError = 0
	SET		@intMapDataMoverID = -1
	SET 	@varSSISPackageName = ''
	
END


  
   
RETURN  
  
  
ERRORHANDLER:  
	 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	  
	 -- Store the Error Message in the var  
	 SELECT @varMessage =  'Error There was a Problem reading the mapSSISLogs Table'  
	  
	 --This will Raise the Error with the SP Name :: Error Message Set Above  
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
	RAISERROR(@varMessage, 16, 1)  
  
RETURN  

go
dba.stagetodbo
go
