CREATE PROCEDURE stage.sp_JobLogic_Northside_C22_Spectrum_Fitness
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
Purpose :	This Proc will run Job specific logic for the Proprietary 
			data feed from Northside to Spectrum Fitness

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		01/31/2007	TD #2112 and ITG #46912

			Gopala					02/16/2009	TD #3406
									Logic to modify ActionFlag = 'N' if rehire or opting in after an opt out
									This will cause the person to not show up as CHANGE in the file creator.

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 1010
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 1


EXEC 	[dbo].[sp_JobLogic_Northside_C22_Spectrum_Fitness]	@intEmployersID, 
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


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 1010
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Northside_C22_Spectrum_Fitness'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'DateOfBirth',	112, 	0


/*************************************************************************
	Strip all commas
*************************************************************************/
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'Title',				',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'FirstName',			',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'LastName',			',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'EmployeeID',		',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'EmailAddress',		',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'HomeAddressLine1',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'HomeAddressLine2',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'HomeCity',			',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'HomeRegion',		',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'HomePostalCode',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'WorkAddressLine1',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'WorkAddressLine2',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'WorkCity',			',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'WorkRegion',		',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'WorkPostalCode',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'Department',		',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'Location',			',', '', 0



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutNISDC22Spectrum',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'LeavingDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutNISDC22Spectrum',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'LeavingDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '72',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112
									
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		/*
		
		
		UPDATE	DO
		SET		[LastName] = P.[LastName],
				[FirstName] = P.[FirstName]
				.
				.
				.
		FROM	DataOutXXX DO
				INNER JOIN Persons P
					ON P.[mapJobsID] = DO.[mapJobsID]
					ON P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		
		
		
		*/
		
		/**********************************************************************************************	
				Update ActionFlag to N if Rehire (TD #3406)
		**********************************************************************************************/
		
		UPDATE	DO
		SET		[ActionFlag] = 'N'
		FROM	DataOutNISDC22Spectrum DO
				INNER JOIN ArchiveDataOutNISDC22Spectrum ADO
					ON 	ADO.[mapJobsID] = DO.[mapJobsID]
					AND ADO.[PersonsID] = DO.[PersonsID]
					AND	ADO.[ActionFlag]	= 'T' --Terminated 
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag]	= 'C'
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
			
	
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutNISDC22Spectrum',
									@vcColumnName	= 'LeavingDate',
									@intTimeOrDays	= 1
	
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Strip all commas
*************************************************************************/
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'Title',				',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'FirstName',			',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'LastName',			',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'EmployeeID',		',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'EmailAddress',		',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'HomeAddressLine1',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'HomeAddressLine2',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'HomeCity',			',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'HomeRegion',		',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'HomePostalCode',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'WorkAddressLine1',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'WorkAddressLine2',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'WorkCity',			',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'WorkRegion',		',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'WorkPostalCode',	',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'Department',		',', '', 0
EXEC sp_br_ReplaceField 	@intEmployersID, @intJobsID, 'DataOutNISDC22Spectrum', 'Location',			',', '', 0


--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0
/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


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
