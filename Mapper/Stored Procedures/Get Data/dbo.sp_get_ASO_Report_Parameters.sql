CREATE PROCEDURE stage.sp_get_ASO_Report_Parameters
       (
		@intJobID int,        
		@intClientID int,
		@ClientName varchar(255) = NULL output,
		@Policy varchar(25) = NULL output,
		@BeginDate datetime = NULL output,
		@EndDate datetime = NULL output,
		@TableName varchar(25) = NULL output,
		@BenefitType varchar(25) = NULL output
       )  
  
AS  
  
  
/******************************************************************  
Purpose :	This Proc will get the inputs required for ASO reports

Inputs  :   			  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		08/14/2011  
  
History:    
 
Notes:  

DECLARE @intJobID			int
DECLARE @intClientID		int

EXEC sp_get_ASO_Report_Parameters @intJobID, @intClientID
  
*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)
DECLARE @dtStart			datetime  
DECLARE @dtEnd				datetime  
DECLARE @intPeriodLength	int
DECLARE @intPeriodEndOffset	int
DECLARE @dtrunDate			datetime 
DECLARE @intFrequency		int
DECLARE @vcClientName		varchar(255)
DECLARE @vcPolicy			varchar(25)
DECLARE @vcFileDir			varchar(1000)
DECLARE @vcFileName			varchar(255)

SET @varSPName = 'sp_get_ASO_Report_Parameters'

/******************************************************************
  Get JobRunLogID
*******************************************************************/
SET @varLogMsg = 'Get JobRunLogID'   

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/******************************************************************  
  Get Company Name  
*******************************************************************/   
SET @varLogMsg = 'Get Company Name'   
  
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'ClientName',  
							@vcRegValue OUTPUT  
         
IF (@vcRegValue IS NOT NULL)  
BEGIN  
	SET @vcClientName = @vcRegValue
END  
  
SET @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
  Get Policy  
*******************************************************************/   
SET @varLogMsg = 'Get Policy'   
  
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'Policy',  
							@vcRegValue OUTPUT  
         
IF (@vcRegValue IS NULL)  
BEGIN  
	SET @varLogMsg = 'Error - Policy Registry Key not Defined!'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END  
ELSE  
BEGIN  
	SET @vcPolicy = @vcRegValue
END  
  
SET @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  
 
/******************************************************************  
  Get BenefitType  
*******************************************************************/   
SET @varLogMsg = 'Get BenefitType'   
  
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'BenefitType',  
							@vcRegValue OUTPUT  
         
IF (@vcRegValue IS NULL)  
BEGIN  
	SET @varLogMsg = 'Error - BenefitType Registry Key not Defined!'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END  
ELSE  
BEGIN  
	SET @BenefitType = @vcRegValue
END  
  
SET @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
  Get Frequency  
*******************************************************************/   
SET @varLogMsg = 'Get Frequency'   
  
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'PeriodFrequency',  
							@vcRegValue OUTPUT  
         
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)  
BEGIN  
	SET @varLogMsg = 'Error - PeriodFrequency Registry Key is not defined or is not an integer!'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END  
ELSE  
BEGIN  
	SET @intFrequency = CONVERT(int, @vcRegValue)  
END  
  
SET @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
  Get Run Date  
*******************************************************************/   
SET @varLogMsg = 'Get Run Date'   
  
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'JobRunDate',  
							@vcRegValue OUTPUT  
         
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)  
BEGIN  
	SET @dtrunDate = GetDate()  
END  
ELSE  
BEGIN  
	SET @dtrunDate = CONVERT(datetime, @vcRegValue)  
END  
  
SET @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  
 
/******************************************************************  
  Get Period Length 
*******************************************************************/   
SET @varLogMsg = 'Get Period Length'   
  
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'PeriodLength',  
							@vcRegValue OUTPUT  
         
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)  
BEGIN  
	SET @varLogMsg = 'Error - PeriodLength Registry Key is not defined or is not an integer!'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END  
ELSE  
BEGIN  
	SET @intPeriodLength = CONVERT(int, @vcRegValue)
		
	IF(@intPeriodLength < 1)
	BEGIN
		SET @varLogMsg = 'Error - PeriodLength must be greater than or equal to 1!'  
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
		RAISERROR(@varLogMsg, 16, 1)  
		RETURN
	END
	
	SET @intPeriodLength = @intPeriodLength - 1
	SET @intPeriodLength = -1*@intPeriodLength
END  
  
SET @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  
 
/******************************************************************  
  Get Period End Offset 
*******************************************************************/   
SET @varLogMsg = 'Get Period End Offset'   
  
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'PeriodEndOffset',  
							@vcRegValue OUTPUT  
         
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)  
BEGIN  
	SET @varLogMsg = 'Error - PeriodEndOffset Registry Key is not defined or is not an integer!!'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN  
END  
ELSE  
BEGIN  
	SET @intPeriodEndOffset = CONVERT(int, @vcRegValue)  
END  
  
SET @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  
  
/******************************************************************  
  Calculate Begin and End Dates  
*******************************************************************/  
   
SET @varLogMsg = 'Calculate Begin and End Dates'   

SET @dtEnd = DATEADD(dd, @intPeriodEndOffset, @dtrunDate)
SET @dtStart = DATEADD(dd, @intPeriodLength, @dtEnd)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END

/******************************************************************  
  Get File Info 
*******************************************************************/   
SET @varLogMsg = 'Get File Info'   
  
SELECT TOP 1 @vcFileDir = FileDirectory, @vcFileName = ISNULL(FileNamePrefix, '') + ISNULL(FileName, '') + ISNULL(FileNameSuffix, '')
FROM mapFileCreator
WHERE mapJobsID = @intJobID
ORDER BY ProcessOrder

IF(RIGHT(RTRIM(@vcFileDir), 1) != '\')
	SET @vcFileDir = @vcFileDir + '\'

SET @vcFileDir = REPLACE(@vcFileDir, 'D:', '\\' + (SELECT ServerName FROM mapServerAddresses WHERE mapServerAddressesID = 10))

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

SET @Policy = @vcPolicy
SET @ClientName = @vcClientName
SET @BeginDate = @dtStart
SET @EndDate = @dtEnd
SEt @TableName = 'Job' + CONVERT(varchar, @intJobID)

--SELECT	@vcPolicy, 
--		@vcClientName, 
--		CONVERT(varchar(10), @dtStart, 120), 
--		CONVERT(varchar(10), @dtEnd, 120), 
--		@vcFileDir + @vcFileName, 
--		'Job' + CONVERT(varchar, @intJobID)
	
RETURN  
  
ERRORHANDLER:  
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
