CREATE PROCEDURE stage.sp_get_VB_Billing_ParametersV2
       (
		@intJobID int,        
		@intClientID int,
		@bitClearLoadTables bit,
		@VBUseChangeView varchar(255) = NULL output,
		@VBViewFrequencyCode varchar(255) = NULL output,
		@VBChangesOnly varchar(255) = NULL output,
		@VBGrouping varchar(255) = NULL output,
		@TDWhereClause varchar(max) = NUll output,
		@TDWhereClauseChange varchar(max) = NUll output
       )  
  
AS  
  
  
/******************************************************************  
Purpose :	This Proc will get the parameters for VB Billing feeds

Inputs  :   			  
    
Returns :   None  
  
Authors :	Dave C		12/18/2012		QC# 169449
  
History:    
 
Notes:  

DECLARE @intJobID			int
DECLARE @intClientID		int

EXEC sp_get_VB_Billing_ParametersV2 @intJobID, @intClientID
  
*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

SET @varSPName = 'sp_get_VB_Billing_ParametersV2'

/******************************************************************
  Get JobRunLogID
*******************************************************************/
SET @varLogMsg = 'Get JobRunLogID'   

EXEC sp_mapGetDBRegValue	@intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/******************************************************************  
  Get Registry Key Values  
*******************************************************************/   
SET @varLogMsg = 'Get Registry Key Values'   
  
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'VBUseChangeView',  
							@VBUseChangeView OUTPUT  
         
EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'VBChangesOnly',  
							@VBChangesOnly OUTPUT  

EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'VBGrouping',  
							@VBGrouping OUTPUT  							

EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'VBViewFrequencyCode',  
							@VBViewFrequencyCode OUTPUT  	
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
  Get VB Groups  
*******************************************************************/   
SET @varLogMsg = 'Get VB Groups'  

SELECT @TDWhereClause = ISNULL(@TDWhereClause + ',','') + '''' + GroupID + ''''
FROM mapJobVBGroup
WHERE mapJobID = @intJobID
	AND Active = 1

SELECT	@TDWhereClause = ISNULL(@TDWhereClause + ',','') + '''' + GroupID + ''''
FROM (Select Distinct GroupId From mapJobVBGroupProduct Where mapJobID = @intJobID And Active = 1) D
	
SET @TDWhereClause = 'WHERE SORCE_GROUP_ID IN (' + IsNull (@TDWhereClause,'-1') + ') '

SET @TDWhereClauseChange = @TDWhereClause + 'AND CHNGE_TYPE_CD IN ''' + @VBViewFrequencyCode + ''''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END 

/******************************************************************  
  Check Parameters
*******************************************************************/   
SET @varLogMsg = 'Check Parameters'   

IF (@VBUseChangeView IS NULL)
BEGIN
	SET @varLogMsg = 'Error - VBUseChangeView Registry Key not defined!'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END
ELSE IF (@VBUseChangeView = '1' AND @VBChangesOnly IS NULL)
BEGIN
	SET @varLogMsg = 'Error - VBChangesOnly Registry Key not defined!  This is required when VBUseChangeView is 1.'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END
ELSE IF (@VBUseChangeView = '1' AND @VBViewFrequencyCode IS NULL)
BEGIN
	SET @varLogMsg = 'Error - VBViewFrequencyCode Registry Key not defined!  This is required when VBUseChangeView is 1.'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END
ELSE IF (@VBUseChangeView NOT IN ('1','0'))
BEGIN
	SET @varLogMsg = 'Error - Expecting a value of 1 or 0 for VBUseChangeView!'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END
ELSE IF (@VBChangesOnly NOT IN ('1','0'))
BEGIN
	SET @varLogMsg = 'Error - Expecting a value of 1 or 0 for VBChangesOnly.'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END
ELSE IF (@VBViewFrequencyCode NOT IN ('WK','BIWK','MTH'))
BEGIN
	SET @varLogMsg = 'Error - Expecting a value of WK, BIWK, or MTH for VBViewFrequencyCode.'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END
ELSE IF ((SELECT COUNT(*) FROM mapJobVBGroup WHERE mapJobID = @intJobID) = 0 And (SELECT COUNT(*) FROM mapJobVBGroupProduct WHERE mapJobID = @intJobID) = 0)
BEGIN
	SET @varLogMsg = 'Error - No groups defined in mapJobVBGroup for job ' + CONVERT(varchar, @intJobID) + '!'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END

/******************************************************************  
  Clear Loading Tables  
*******************************************************************/   
IF (@bitClearLoadTables = 1)  
BEGIN
	SET @varLogMsg = 'Clear Loading Tables'   

	EXEC sp_VBBilling_Purge_Load_Tables @intJobID

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	  
	IF @@ERROR != 0     
	 BEGIN    
	  SET @intError = 1    
	  GOTO ERRORHANDLER    
	 END  
END

RETURN  
  
ERRORHANDLER:  
 	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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
	
GO


EXEC	dba.StageToDBO

GO