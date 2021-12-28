CREATE PROCEDURE [Stage].[sp_JobLogic_NISD_C19_Cancer_AllState]
	(  
		@intEmployersID		as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges  	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			10/27/2006

History:	Anthony Bowman		05/09/2008
			TD# 2974 - Update Termination Logic in Termination Date field.
			
			Anthony Bowman		08/05/2008
			TD# 3068 - Update Termination Logic to subtract 1 day from CoverageBeginDate

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 958
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_NISD_C19_Cancer_AllState]	@intEmployersID, 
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
	SET		@intJobsID 			= 958
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_NISD_C19_Cancer_AllState'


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
		eeDependentRelationID
*************************************************************************/
UPDATE	D
SET		[OtherRelationshipText]	= DR.[RelationShipName]
FROM	DataOutNISDC19CancerDep AS D
		INNER JOIN cameeDependentRelation AS DR	ON	DR.[eeDependentRelationID]	IN	(25, 27, 61, 62)
												AND	CAST(DR.[eeDependentRelationID] AS varchar)	= D.[OtherRelationshipText]
WHERE	D.[mapJobsID] = @intJobsID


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
BUSINESS RULE	DependentDateofBirth
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'EmployeesSSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'Premium', 		'.', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'DateofBirth',			112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'DateofHire',			112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'Dateof1stDeduction',	112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'RequestedEffDate',		112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'DateSigned',			112, 	0


EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC19CancerDep', 'EmployeesSSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC19CancerDep', 'DependentSSN', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerDep', 'DependentDateofBirth',	112, 	0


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
									@varTableName			= 'DataOutNISDC19CancerEmp',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '24',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		UPDATE	DO
		SET		
				[EmployeesSSN] 	= 	P.[SSN],
				[LastName] 		= 	P.[LastName],
				[FirstName] 	= 	P.[FirstName],
				[MiddleInitial] = 	P.[MiddleName],
				[Sex] 			= 	P.[eeGenderID],
				[DateofBirth] 	= 	P.[DateofBirth],
				[DateofHire] 	= 	P.[HireDate],
				[Address] 		= 	P.[Address] + ' ' + ISNULL(P.[Address2], ' '),
				[City] 			= 	P.[City],
				[State] 		= 	P.[State],
				[Zip] 			= 	P.[Zip]
		FROM	DataOutNISDC19CancerEmp AS DO
				INNER JOIN PersonsCampus AS P	ON 	P.[mapJobsID] 	= 	DO.[mapJobsID]
												AND	P.[MapperID] 	= 	DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		
		
		UPDATE	DO
		SET		
				[EmployeesSSN] 				= 	P.[SSN],
				[DependentLastName] 		= 	D.[LastName],
				[DependentFirstName] 		= 	D.[FirstName],
				[DependentMiddleInitial] 	= 	D.[MiddleName],
				[DependentSex] 				= 	D.[eeGenderID],
				[DependentDateofBirth] 		= 	D.[DateofBirth],
				[DependentSSN] 				= 	D.[SSN]
		FROM	DataOutNISDC19CancerDep AS DO
				INNER JOIN PersonsCampus AS P		ON 	P.[mapJobsID] 	= 	DO.[mapJobsID]
													AND	P.[MapperID] 	= 	DO.[PersonsMapperID]
				INNER JOIN DependentsCampus AS D	ON 	D.[mapJobsID] 	= 	DO.[mapJobsID]
													AND	D.[MapperID] 	= 	DO.[MapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		
		/*********************************************************************************************
				TD# 2974 - Update Termination Logic in Termination Date field.
				TD# 3068 - Update Termination Logic to subtract 1 day from CoverageBeginDate
		*********************************************************************************************/
		SET @varLogMsg = 'Update Termination Date'
		
		Update DO
		SET TerminationDate = ISNULL(convert(varchar,PC.[CoverageEndDate],112),convert(varchar,DATEADD(day,-1,PC.[CoverageBeginDate]),112))
		From DataOutNISDC19CancerEmp DO 
			INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 				= 	DO.[PersonsID]
			INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
													AND PROD.[EmployerKey]			=	'24'
			INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
													AND	OPT.[ProductsID]			= 	PC.[ProductsID]
													AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		WHERE	DO.[mapJobsID] = @intJobsID 
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send term'

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutNISDC19CancerEmp',
									@vcColumnName	= 'TerminationDate',
									@intTimeOrDays	= 1
		
		
		UPDATE	DOD
		SET		[ErrorFlag] = DOE.[ErrorFlag]
		FROM	DataOutNISDC19CancerDep AS DOD
				INNER JOIN DataOutNISDC19CancerEmp AS DOE	ON	DOE.[mapJobsID]	= 	DOD.[mapJobsID]
															AND	DOE.[PersonsID]	=	DOD.[PersonsID]
															AND	DOE.[ErrorFlag] IS	NOT NULL
		WHERE	DOD.[mapJobsID] = @intJobsID
		AND		DOD.[ErrorFlag] IS NULL
		
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	
UPDATE	D
SET		[StatusCode]	=	D.[ActionFlag]
FROM	DataOutNISDC19CancerEmp AS D
WHERE	[mapJobsID] = @intJobsID
AND		[ActionFlag] IS NOT NULL

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET @varLogMsg = 'Term add-back Formatting'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'EmployeesSSN', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'DateofBirth',			112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'DateofHire',			112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'Dateof1stDeduction',	112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'RequestedEffDate',		112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'DateSigned',			112, 	0
EXEC sp_br_ChangeDateFormat		@intEmployersID, @intJobsID, 'DataOutNISDC19CancerEmp', 'TerminationDate',		112,	0  

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC19CancerDep', 'EmployeesSSN', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC19CancerDep', 'DependentDateofBirth',	112, 	0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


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