CREATE PROCEDURE [Stage].[sp_JobLogic_Sprint_Nextel_C01_Unum_LTC]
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
			data feed from Sprint\Nextel to Unum LTC

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		01/02/2007		TD #2024 (BAEDI) and ITG #46912

History:	Richard W Collins		05/02/2007		TD #2024 (BAEDI) and ITG #53925
				Fixed logic in Opt-out section to not fill in fields AD,AE when a termination occurs
			
			Eric Vaughn				03/25/2008		TD #2919 (BAEDI) and ITG #75942
			Updated logic that errors out Terms after they've been sent once.
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 42
SET		@intJobsID 			= 997
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Sprint_Nextel_C01_Unum_LTC]		@intEmployersID, 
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

	SET 	@intEmployersID		= 42
	SET		@intJobsID 			= 997
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Sprint_Nextel_C01_Unum_LTC'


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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC02UnumLTC', 'SignatureDate',110,0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC02UnumLTC', 'BenefitEffectiveDate',110,0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC02UnumLTC', 'DOB',110,0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC02UnumLTC', 'DOH',110,0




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
						Update Records added back from Archive to have most recent Demographic
						data, salary and division.
		**********************************************************************************************/
		SET @varLogMsg = 'Update Demographic data from Campus on term records'	
		
		UPDATE		DO
		SET			-- Division	=	CASE WHEN CL.[EmployerKey] = '03' THEN '0003' ELSE '0001' END,
					UserEmail	=	CASE WHEN CL.[EmployerKey] = '03' THEN PIV.[InfoField8] ELSE NULL END,
					FirstName	=	LEFT(P.[FirstName],15),
					MiddleName	=	LEFT(P.[MiddleName],15),
					LastName	=	LEFT(P.[LastName],15),
					City		=	P.[City],
					State		=	P.[State],
					Zip			=	P.[Zip],
					DOB			=	P.[DateOfBirth],
					Suffix		=	LEFT(P.[NameSuffix],5),
					Gender		=	CASE WHEN CL.EmployerKey in ('1','2') THEN 'M' ELSE P.[eeGenderID] END,
					DOH			=	P.[AdjustedHireDate]
		FROM		DataOutSprintC02UnumLTC	DO
					INNER JOIN Persons50 AS P
						ON	P.[mapJobsID]		=	DO.[mapJobsID]
						AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN PersonInfoValue50 PIV
						ON  PIV.[mapJobsID]		=	P.[mapJobsID]
						AND PIV.[PersonsID]		=	P.[PersonsID]
					INNER JOIN camClasses AS CL
						ON 	P.[eeClassID] 		= 	CL.[eeClassID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'

		/***********************************************************
			Business rule formatting from Campus Demographic updates
		***********************************************************/
		SET @varLogMsg = 'Business rule formatting from Campus Demographic updates'

		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC02UnumLTC', 'DOB',110,0
		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSprintC02UnumLTC', 'DOH',110,0
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/***********************************************************
			Conversions from Campus Demographic updates
		***********************************************************/
		SET @varLogMsg = 'Conversions from Campus Demographic updates'

		EXEC sp_Conversion_ForJobTables	@intEmployersID, 
										@intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		/***********************************************************
		
			Employee Terminated from Employment (PersonsStatus = 1) 
		***********************************************************/
		SET @varLogMsg = 'Update Term Reason - Employment terminated'	
		
		UPDATE		DO
		SET			[TermReason]	=	'TE',
					[TermDate]		=	P.[TerminationDate]
		FROM		DataOutSprintC02UnumLTC DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	= 	1
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
			
		/***********************************************************
			Opt-Out
		***********************************************************/
		SET @varLogMsg = 'Update Term Reason - Opt-Out'	
		
		UPDATE		DO
		SET			[BenefitTermDate]	=	CASE 
											WHEN Month(DateAdd(d,-1,PC.[AssignmentDate])) = 12 THEN '1-1-' + Cast(Year(DateAdd(d,-1,PC.[AssignmentDate]))+1 as varchar) 
											ELSE Cast(Month(DateAdd(d,-1,PC.[AssignmentDate]))+1 as varchar) + '-1-' + Cast(Year(DateAdd(d,-1,PC.[AssignmentDate])) as varchar) END,
					[BenefitTermReason]	=	'TC'
		FROM		DataOutSprintC02UnumLTC DO
						INNER JOIN ArchiveDataOutSprintC02UnumLTC ADO
							ON		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
							AND		ADO.[MapperID]		=	DO.[MapperID]	
						INNER JOIN	Persons50 AS P	
							ON		P.[mapJobsID]		=	DO.[mapJobsID]
							AND		P.[PersonsID]		=	DO.[PersonsID]	
						INNER JOIN PersonCoverage50 AS PC
								ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
								AND	PC.[EmployersID] 	= 	P.[EmployersID]
								AND	PC.[PersonsID] 		= 	P.[PersonsID]
						INNER JOIN camProducts AS PROD
								ON 	PROD.[EmployersID]	= 	PC.[EmployersID]
								AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
								AND	PROD.[EmployerKey]	=	'43'
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'
		AND			ISNULL(DO.[TermReason],'') != 'TE'
		AND			PC.[CoverageEndDate] IS NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/**********************************************************************************************	
		--				Do not send "New" records for employee termination
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send New terms'	
		
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutSprintC02UnumLTC DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[TermReason] IS NOT NULL
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		/**********************************************************************************************	
						Sent Terms Once
		*********************************************************************************************
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutSprintC02UnumLTC',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
									
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutSprintC02UnumLTC',
									@vcColumnName	= 'BenefitTermDate',
									@intTimeOrDays	= 1			
									
		*/

		/*********************************************************
				Error out old Terms
		*********************************************************/		
		SET @varLogMsg = 'Error out old Terms'

		UPDATE	DO
		SET		[ErrorFlag] = '2'
		FROM	DataOutSprintC02UnumLTC DO
		INNER JOIN ArchiveDataOutSprintC02UnumLTC ADO
							ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
							AND	ADO.[PersonsID]			=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(ADO.[ActionFlag],'') = 'T'
		AND		ISNULL(DO.[ActionFlag],'') = 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
									

		
		

		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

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

/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/
SET @varLogMsg = 'Clear eEnroll2 field'

UPDATE	DO
SET		[eEnroll2] = NULL
FROM 	DataOutSprintC02UnumLTC DO
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutSprintC02UnumLTC DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutSprintC02UnumLTC DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
SET @varLogMsg = 'Update eEnroll2 field for 1st record only'


UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutSprintC02UnumLTC DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[RecordID]	=	@intTopRecordID	

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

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