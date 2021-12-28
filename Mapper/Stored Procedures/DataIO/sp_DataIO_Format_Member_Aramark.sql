create procedure [dbo].[sp_DataIO_Format_Member_Aramark]
       (  
        @intClientID       int,  
        @intJobID          int 
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose :	This Proc will update the DataIOMemberCoverage table to place
			   change codes per Aramark specifications. N = A and T = D.  
            Update DataIOMember Pay Status Code Weekly = 52 and BiWeekly = 26			
  
Table(s):	DataIOMemberCoverage	
            DataIOMember	
   			 
Inputs  :   mapClientID  
			   mapJobID  
    
Returns :   None  
  
Authors :	Ben Knox		08/16/2011  
  
History:    

Notes:
*******************************************************************/  
  
DECLARE @intError			   int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)
DECLARE @varDWGroupID		varchar(20)
DECLARE	@intJobRunLogID	int
DECLARE	@vcRegValue			varchar(255)

/******************************************************************
  Get JobRunLogID
*******************************************************************/

SELECT @varDWGroupID = dwSrcGroupID
FROM mapDWEmployers
WHERE mapClientID = @intClientID

SET  @varSPName = 'sp_DataIO_Format_Member_Aramark'  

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
   Update Data to DataIOMemberCoverage
*******************************************************************/  
   
SET @varLogMsg = 'Update DataIOVWBBill'

UPDATE DataIOVwbBilling SET mapActionCode = 'A', ChangeCode = 'A'
     WHERE mapActionCode = 'N' 
     and mapJobID=@intJobID 
     and mapClientID=@intClientID
     and mapJobRunLogID = @intJobRunLogID

UPDATE DataIOVwbBilling SET mapActionCode = 'D', ChangeCode = 'D' 
     WHERE mapActionCode = 'T' 
     and mapJobID=@intJobID 
     and mapClientID=@intClientID
     and mapJobRunLogID = @intJobRunLogID

UPDATE DataIOVwbBilling SET FrequencyCode = '26' 
     WHERE FrequencyCode = 'BIWKY' 
     and mapJobID=@intJobID 
     and mapClientID=@intClientID
     and mapJobRunLogID = @intJobRunLogID

UPDATE DataIOVwbBilling SET FrequencyCode = '52' 
     WHERE FrequencyCode = 'WEEK' 
     and mapJobID=@intJobID 
     and mapClientID=@intClientID
     and mapJobRunLogID = @intJobRunLogID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END     


/******************************************************************  
    
*******************************************************************/  
   
SET @varLogMsg = ' '
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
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
