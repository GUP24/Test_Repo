CREATE PROCEDURE [dbo].[sp_Report_JobChecks]  
        (  
        	@intJobsID		   as int 

        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : 	This Proc will report abnormal settings for a particular job
			given a set of rules
  
Inputs  :  	intJobsID - JobsID
    
Returns :   None  
  
Authors : 	Richard W Collins  09/11/2006  
  
History:   
  
Notes:    
  
Sample:  

DECLARE 	@intJobsID		int

SET			@intJobsID	= xxx
  
exec sp_Report_JobChecks @intJobsID

*******************************************************************/  
  
DECLARE @intError     int  
DECLARE @varMessage     varchar(255)  
DECLARE @varSPName     varchar(50)  
  
/*  
   
 DECLARE @intJobsID     	int  
  
 SET  	@intJobsID      	= xxx  
  
*/  

DECLARE @intEmployersID as int
DECLARE @varJobName as varchar(200)
DECLARE @intOutbound as int
DECLARE @intProd as int

DECLARE @intRuleCount as int
DECLARE @intRuleCountTotal as int
DECLARE @varRuleSQL as varchar(6000)
DECLARE @varSQL as varchar(8000)
DECLARE @varRuleType as varchar(15)
DECLARE @varRuleMessage as varchar(255)
DECLARE @varNOT as varchar(10)
DECLARE @varJobsID as varchar(10)

CREATE TABLE #tmpErrors
(
	EmployersID int,
	JobsID int,
	JobName varchar(200),
	ErrorType varchar(15),
	ErrorName varchar(4000)
	
)

CREATE TABLE #tmpRules
(
	RuleCount int Identity(1,1) NOT NULL,
	mapSyncErrorRulesID int NULL
)


SET NOCOUNT ON  

SET @intRuleCount = 0

SELECT 	@intEmployersID = 	mapEmployersID,
		@varJobName		=	JobName,
		@intOutbound    = 	CASE WHEN [Direction] = 'OUT' THEN 1 ELSE 0 END,
		@varJobsID		= 	LTRIM(RTRIM(Cast(mapJobsID as varchar)))
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

IF(@intOutbound = 1)
	SELECT 	@intProd = CASE WHEN msa.[ServerName] LIKE 'CAEDBS32%' THEN 0 ELSE 1 END
	FROM	mapJobs mj
			INNER JOIN mapServerAddresses msa
				ON msa.mapServerAddressesID = mj.DestServerAddressID
	WHERE	mj.[mapJobsID] = @intJobsID
ELSE
	SELECT 	@intProd = CASE WHEN msa.[ServerName] LIKE 'CAEDBS32%' THEN 0 ELSE 1 END
	FROM	mapJobs mj
			INNER JOIN mapServerAddresses msa
				ON msa.mapServerAddressesID = mj.SourceServerAddressID
	WHERE	mj.[mapJobsID] = @intJobsID


PRINT 'OUTBOUND ' + Cast(@intOutbound as varchar)
PRINT 'Prod ' + Cast(@intProd as varchar)

/***************************************
	Load Appliciable rules to tmp table
****************************************/

INSERT INTO #tmpRules (mapSyncErrorRulesID)
SELECT 	mapSyncErrorRulesID
FROM	mapSyncErrorRules
WHERE	(mapJobsID = @intJobsID OR mapJobsID = -1)
AND		(ProductionRule = @intProd OR ProductionRule = -1)
AND		(OutboundRule = @intOutbound OR OutboundRule = -1)


SELECT 	@intRuleCountTotal = count(*)
FROM	#tmpRules


WHILE (@intRuleCount < @intRuleCountTotal)
BEGIN
	SET @intRuleCount = @intRuleCount + 1
	
	SELECT 	@varRuleSQL = JobRuleSQL,
			@varRuleType = JobRuleType,
			@varRuleMessage = RuleMessage,
			@varNOT = CASE WHEN [UseNOT] = 0 THEN '' ELSE ' NOT ' END
	FROM	mapSyncErrorRules m
			INNER JOIN #tmpRules t
				ON t.mapSyncErrorRulesID = m.mapSyncErrorRulesID
	WHERE	t.[RuleCount]  = @intRuleCount
	

	
	SET @varSQL = 
'
IF ' + ISNULL(@varNOT,'') + ' EXISTS ( ' + REPLACE(@varRuleSQL,'@intJobsID',@varJobsID) + ') 
	INSERT INTO #tmpErrors (EmployersID,JobsID,JobName,ErrorType,ErrorName)
	SELECT  ' + Cast(@intEmployersID as varchar) + ',
			' + @varJobsID + ',
			''' + ISNULL(@varJobName,'') + ''',
			''' + ISNULL(@varRuleType,'') + ''',
			''' + ISNULL(@varRuleMessage,'') + '''
			
'			

	EXEC (@varSQL)
	
END




SELECT 	* 
FROM	#tmpErrors
ORDER BY 
		ErrorName


DROP TABLE #tmpErrors
DROP TABLE #tmpRules


   
RETURN  
  
  
ERRORHANDLER:  
	 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	  
	 -- Store the Error Message in the var  
	 SELECT @varMessage =   
	  CASE @intError  
	   WHEN 1 THEN 'Error There was a Problem Populating the temp table for clearing data from Mapper'  
	   WHEN 2 THEN 'Error There was a Problem Determining the # of tables to delete'
	   WHEN 3 THEN 'Error There was a Problem Executing the dynamic SQL for deleting Tables'  
	  END  
	  
	 --This will Raise the Error with the SP Name :: Error Message Set Above  
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
	RAISERROR(@varMessage, 16, 1)  
  
RETURN  

go
dba.stagetodbo
go
