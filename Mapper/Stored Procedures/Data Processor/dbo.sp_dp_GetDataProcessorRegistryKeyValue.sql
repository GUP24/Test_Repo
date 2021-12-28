CREATE PROCEDURE stage.sp_dp_GetDataProcessorRegistryKeyValue  
        (  
        	@intJobType			as int,
        	@varKeyName			as varchar(255),
       		@varKeyValue		as varchar (255) OUTPUT
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : 	This Proc return the KeyValue for a given KeyName and JobType
  
Inputs  :  	@intJobType - Job Type
			@varKeyName - Key name in mapDataProcessorRegistry
    
Returns :   @varKeyValue - Key Value in mapDataProcessorRegistry
  
Authors : 	Richard W Collins  02/23/2006  
  
History:   
  
Notes:    
  
Sample:  
DECLARE 	@intJobType		int
DECLARE 	@varKeyName		varchar(255)
DECLARE 	@varKeyValue	varchar(255)
SET			@intJobType		= 1
SET			@varKeyName		= 'AlwaysRefreshMapperData'
  
exec sp_dp_GetDataProcessorRegistryKeyValue @intJobType, @varKeyName, @varKeyValue OUTPUT
print @varKeyValue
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
  
-- Populate KeyValue for all JobTypes with a given KeyName
SELECT 	@varKeyValue = KeyValue 
FROM    mapDataProcessorRegistry mdpr
WHERE 	mdpr.[Active]   		=  	1
AND		mdpr.[KeyName]  		=  	@varKeyName
AND		mdpr.[mapJobsTypeID]	=	-1
-- Override, if present, KeyValue for specific JobType for a given KeyName
SELECT 	@varKeyValue = KeyValue 
FROM    mapDataProcessorRegistry mdpr
WHERE 	mdpr.[Active]   		=  	1
AND		mdpr.[KeyName]  		=  	@varKeyName
AND		mdpr.[mapJobsTypeID]	=	@intJobType
IF @@ERROR != 0   
 	BEGIN  
  		SET @intError = 1
  		GOTO ERRORHANDLER  
 	END  
  
  
   
RETURN  
  
  
ERRORHANDLER:  
	 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	  
	 -- Store the Error Message in the var  
	 SELECT @varMessage =   
	  	CASE @intError  
			WHEN 1 THEN 'Error There was a Problem Populating the KeyValue'  
	  	END  
	  
	 --This will Raise the Error with the SP Name :: Error Message Set Above  
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
	RAISERROR(@varMessage, 16, 1)  
  
RETURN  

go
dba.stagetodbo
go
