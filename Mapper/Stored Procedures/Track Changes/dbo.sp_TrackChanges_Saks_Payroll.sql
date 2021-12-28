CREATE PROCEDURE stage.sp_TrackChanges_Saks_Payroll  
        (    
          @intClientID		 as int,     
          @intJobID			 as int, 
          @intJobRunLogID	 as int,    
          @intTestMode		 as int,    
          @intAuditMode		 as int,
          @intTrackChanges	 as int         
        )    
  
  
AS  

/******************************************************************  
Purpose :	This Proc will perform post-track change logic for the 
			Saks P01
  
Inputs  :   ClientID  
			JobID  
			LoadLogID  
			TestMode  
			AuditMode  
			Print SQL Only    
  
Returns :   None  
  
Authors :	Jeremy Gannaway   02/23/2011
  
History:   
  
Notes:   

Example:	EXEC dbo.[sp_TrackChanges_Saks_Payroll]	@intClientID=20012, 
														@intJobID=1461, 
														@intJobRunLogID =-1,
														@intTestMode=0,
														@intAuditMode=0,
														@intTrackChanges=1
														
*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)
DECLARE	@vcRegValue			varchar(255)

DECLARE @intLastJobRunLogID	int

SET  @varSPName = 'sp_TrackChanges_Saks_Payroll'  

/*************************************************************************
Set First Time Approved Leave or Claim
*************************************************************************/ 
Set @varLogMsg = 'Set First Time Approved Leave or Claim'

Update D
Set Field49 =	Case D.mapActionCode
					When 'N' Then 'Y'
					Else 'N'
				End
From DataIOGenericFMLA D
WHERE D.mapJobID = @intJobID
	And Field1 = 'D'
	
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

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
