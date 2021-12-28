create procedure stage.sp_br_SDCC_PO2_VWB
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int, 
				@intLogLoadID as int
	    )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Clay County PO2
			VWB PayCycle interface based off of a sp_br_ClayCounty_PO2 registry key.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Anthony Bowman		08/13/2008	

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx


EXEC 	[dbo].[sp_br_SDCC_PO2_VWB]	@intEmployersID, 
											@intJobsID
											
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= xx
	SET		@intJobsID 			= xxx
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_br_SDCC_PO2_VWB'





		
/*************************************************************************
	Modify EEStatusChangeDate field 
*************************************************************************/
BEGIN
		SET @varLogMsg = 'Update eeStatusChangeDate for eePersonStatusID of 1,5,13,15,16'
				
		UPDATE      DO
        SET         DO.[eeStatusChangeDate]       =     Convert(varchar,PC.[TerminationDate],101)
			FROM  DataOutVWBPayCycle DO 
			Inner Join PersonsCampus PC
				ON DO.PersonsID = PC.PersonsID
				AND DO.MapJobsID = PC.mapJobsID
				AND PC.eePersonStatusID IN(1,5,13,15,16)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
END
	

BEGIN
		SET @varLogMsg = 'Update eeStatusChangeDate for eePersonStatusID of 2'
				
		UPDATE      DO
        SET         DO.[eeStatusChangeDate]       =     Convert(varchar,PC.[DeathDate],101)
			FROM  DataOutVWBPayCycle DO 
			Inner Join PersonsCampus PC
				ON DO.PersonsID = PC.PersonsID
				AND DO.MapJobsID = PC.mapJobsID
				AND PC.eePersonStatusID = 2
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
END


BEGIN
		SET @varLogMsg = 'Update eeStatusChangeDate for eePersonStatusID of 3'
				
		UPDATE      DO
        SET         DO.[eeStatusChangeDate]       =     Convert(varchar,PC.[RetirementDate],101)
			FROM  DataOutVWBPayCycle DO 
			Inner Join PersonsCampus PC
				ON DO.PersonsID = PC.PersonsID
				AND DO.MapJobsID = PC.mapJobsID
				AND PC.eePersonStatusID =3
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
END




/*************************************************************************
	Anthony - TD #3056 - Update EmploymentStatus
*************************************************************************/
Begin
		SET @varLogMsg = 'Update EmploymentStatus for Terminated'
		
		UPDATE 		DO
		SET			[EmploymentStatus] 	= 'Terminated'
		FROM DataOutVWBPayCycle AS DO 
			INNER JOIN PersonsCampus PC 
						on DO.[mapJobsID] = PC.[mapJobsID]
						and DO.[PersonsID] = PC.[PersonsID]
		Where PC.eePersonStatusID IN(5,13,15,16)
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

End

Begin
		SET @varLogMsg = 'Update EmploymentStatus for Retired'
		
		UPDATE 		DO
		SET			[EmploymentStatus] 	= 'Retired'
		FROM DataOutVWBPayCycle AS DO 
			INNER JOIN PersonsCampus PC 
						on DO.[mapJobsID] = PC.[mapJobsID]
						and DO.[PersonsID] = PC.[PersonsID]
		Where PC.eePersonStatusID = 3
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

End

Begin

		SET @varLogMsg = 'Update EmploymentStatus for Deceased'
		
		UPDATE 		DO
		SET			[EmploymentStatus] 	= 'Deceased'
		FROM DataOutVWBPayCycle AS DO 
			INNER JOIN PersonsCampus PC 
						on DO.[mapJobsID] = PC.[mapJobsID]
						and DO.[PersonsID] = PC.[PersonsID]
		Where PC.eePersonStatusID = 2
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

End

Begin

		SET @varLogMsg = 'Update EmploymentStatus for Active'
		
		UPDATE 		DO
		SET			[EmploymentStatus] 	= 'Active'
		FROM DataOutVWBPayCycle AS DO 
			INNER JOIN PersonsCampus PC 
						on DO.[mapJobsID] = PC.[mapJobsID]
						and DO.[PersonsID] = PC.[PersonsID]
		Where PC.eePersonStatusID = 14
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

End
	
Begin

		SET @varLogMsg = 'Update EmploymentStatus for LOA with eeClassID = 58'
		
		UPDATE 		DO
		SET			[EmploymentStatus] 	= 'On LOA'
		FROM DataOutVWBPayCycle AS DO 
			INNER JOIN PersonsCampus PC 
						on DO.[mapJobsID] = PC.[mapJobsID]
						and DO.[PersonsID] = PC.[PersonsID]
		Where PC.eePersonStatusID = 1 and PC.eeClassID = 58
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

End

Begin

		SET @varLogMsg = 'Update EmploymentStatus for Terminated with eeClassID != 58'
		
		UPDATE 		DO
		SET			[EmploymentStatus] 	= 'Terminated'
		FROM DataOutVWBPayCycle AS DO 
			INNER JOIN PersonsCampus PC 
						on PC.[mapJobsID] = DO.[mapJobsID]
						and PC.[PersonsID] = DO.[PersonsID]
		Where PC.eePersonStatusID = 1 and PC.eeClassID != 58
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

End





RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
