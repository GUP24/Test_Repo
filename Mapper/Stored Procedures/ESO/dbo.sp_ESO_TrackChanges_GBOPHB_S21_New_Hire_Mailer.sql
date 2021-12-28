CREATE PROCEDURE stage.sp_ESO_TrackChanges_GBOPHB_S21_New_Hire_Mailer
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job ESO track change logic for the 
			GBOPHB S21 New Hire Mailer

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Anthony Bowman		11/20/2008 TD#3191 (BAEDI)

History:	Richard W Collins	08/12/2009 TD#3554 (BAEDI)
			Added logic to error out unmapped Events and to reset ActionFlag to N
			once this error is resolved.
			
			Gopala				01/25/2009	TD #3707
			Added logic to check registry key OE_Eligibility_Date for OE cut-off date (for Events)
			This is done once a year during open enrollment. 
			OE_Eligibility_Date value should be '0' normally and with a cut-off date during OE (added by the business)

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 68
SET		@intJobsID 			= 1231
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_ESO_TrackChanges_Colorado_PERA_S22_New_Hire_Mailer]	@intEmployersID, 
																		@intJobsID,
																		@intLogLoadID,
																		@intTestMode,
																		@intAuditMode,
																		@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE @varParamList			varchar (200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)



/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 68
	SET		@intJobsID 			= 1231
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_ESO_TrackChanges_GBOPHB_S21_New_Hire_Mailer'


/********************************************************************************************

	 	Event  Logic Section for OE only - #3707
	 	
********************************************************************************************/	

DECLARE @dtevarEligibilityDate	smalldatetime 
DECLARE @varEligibilityDate varchar(50)

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'OE_Eligibility_Date', @varEligibilityDate OUTPUT

IF(ISNULL(@varEligibilityDate,'') != '0')
BEGIN
	SELECT @dtevarEligibilityDate = cast(@varEligibilityDate as smalldatetime)
	UPDATE	DO
	SET		[Event] = 	CASE DO.Event 
							WHEN 'M2' THEN 'M4'
							WHEN 'M3' THEN 'M5'
							ELSE DO.[Event]
					  	END
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND DO.[HireDate] <	@dtevarEligibilityDate
END

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END

/********************************************************************************************

	 	Termination Reason  Logic Section
	 	
********************************************************************************************/	



	/**********************************************************************************************	
		 - Err out all except 'N' (new hires) and 'C' (Rehires)

	**********************************************************************************************/
	UPDATE	DO
	SET		DO.[ErrorFlag] = '1'
	FROM	DataOutESO DO
			INNER JOIN	ArchiveDataOutESO ADO
				ON	DO.[MapperID]		=	ADO.[MapperID]
				AND	DO.[mapJobsID]		= 	ADO.[mapJobsID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		ISNULL(DO.[ErrorFlag],'') = ''
	AND		DO.[ActionFlag] NOT IN ('N', 'C')

	/**********************************************************************************************	
		 - Err out Change records for non-rehires 

	**********************************************************************************************/
	UPDATE	DO
	SET		DO.[ErrorFlag] = '2'
	FROM	DataOutESO DO
			INNER JOIN	ArchiveDataOutESO ADO
				ON	DO.[MapperID]		=	ADO.[MapperID]
				AND	DO.[mapJobsID]		= 	ADO.[mapJobsID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		ISNULL(DO.[ErrorFlag],'') = ''
	AND		DO.[ActionFlag] IN ('C')
	AND		DO.[eePersonStatusID] != 14

	/**********************************************************************************************	
		 - Err out records with death status 
	**********************************************************************************************/
	UPDATE	DO
	SET		DO.[ErrorFlag] = '3'
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[eePersonStatusID] = 2
	AND		ISNULL(DO.[ErrorFlag],'') = ''
	AND		DO.[ActionFlag] IS NOT NULL

	/**********************************************************************************************	
		TD #3554
		
		Err #4 - records without a valid mailing status
	**********************************************************************************************/
	SET @varLogMsg = 'Err #4 - records without a valid mailing status'
	
	UPDATE	DO
	SET		DO.[ErrorFlag] = '4'
	FROM	DataOutESO DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		DO.[Event] NOT IN ('M1','M2','M3','M4','M5') --#3707
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/********************************************************************************************

	 	END  Termination Reason  Logic Section
	 	
********************************************************************************************/	



/********************************************************************************************

	 	Termination Date Logic
	 	
********************************************************************************************/	


	/*************************************************************************
			Termination Date - Termination
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event T - Termination'

	UPDATE	DO
	SET		[TerminationDate] 		= 	P.[TerminationDate]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[TerminationReason] = 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	/*************************************************************************
			Termination Date - Retirement
	*************************************************************************/

	SET @varLogMsg = 'Employee Termination Date - Event R - Retirement'

	UPDATE	DO
	SET		[TerminationDate] 		= 	POD.[OrgDate2]
	FROM	DataOutESO AS DO
			INNER JOIN Persons66 P
				ON	P.[mapJobsID]				=	DO.[mapJobsID]
				AND	P.[PersonsID]				=	DO.[PersonsID]
			INNER JOIN PersonOrgDateValue50 POD
				ON	POD.[mapJobsID]				=	DO.[mapJobsID]
				AND	POD.[PersonsID]				=	DO.[PersonsID]				
	WHERE	DO.[mapJobsID] 	= @intJobsID
	AND		DO.[TerminationReason] = 'R'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/********************************************************************************************

	 	END Termination Date Logic
	 	
********************************************************************************************/	




/**********************************************************************************************	
	TD #3554

	Reset ActionFlag to N for new records errored out previously
**********************************************************************************************/
SET @varLogMsg = 'Err #4 - records without a valid mailing status'

UPDATE	DO
SET		DO.[ActionFlag] = 'N'
FROM	DataOutESO DO
		INNER JOIN ArchiveDataOutESO ADO
			ON	DO.[PersonsID]	=	ADO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ADO.[ActionFlag] = 'N'
AND		ADO.[ErrorFlag] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/********************************************************************************************

	 	EXCLUSION LOGIC
	 	
********************************************************************************************/	


	

/********************************************************************************************

	 	END Termination Date Logic
	 	
********************************************************************************************/	
				
	
SET NOCOUNT OFF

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
