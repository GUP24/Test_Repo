CREATE PROCEDURE stage.sp_JobLogic_NISD_C25_CriticalIllness_AllState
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

Authors	:	Bobby Viall			10/07/2009

			Gopala				01/27/2010	Modified
								Modified MiddleInitial logic to use 1 char instead of the entire name
								Was causing truncation error.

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
SET		@intJobsID 			= 1348
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_NISD_C25_CriticalIllness_AllState]	@intEmployersID, 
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

SET @varStoredProc = 'sp_JobLogic_NISD_C25_CriticalIllness_AllState'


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
SET		[OtherRelationshipText]		=	DR.[RelationShipName]
FROM	DataOutNISDC25CriticalIllnessDep AS D
INNER JOIN cameeDependentRelation AS DR	
	ON	DR.[eeDependentRelationID]	IN	(25, 27, 61, 62)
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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'EmployeeSSN',	'-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'Premium', 	'.', '', 0
--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'AnnualSalary','.', '', 0
EXEC sp_br_RoundToWholeNumber	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'AnnualSalary'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'DateofBirth',			112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'DateofHire',			112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'DateofFirstDeduction',112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'RequestedEffDate',	112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'DateSigned',			112, 	0
EXEC sp_br_ChangeDateFormat		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'TerminationDate',		112,	0


EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessDep', 'EmployeeSSN',	'-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessDep', 'DependentSSN','-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessDep', 'DependentDateofBirth',112, 	0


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
									@varTableName			= 'DataOutNISDC25CriticalIllnessEmp',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '26',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		UPDATE	DO
		SET		
				[EmployeeSSN] 	= 	P.[SSN],
				[LastName] 		= 	P.[LastName],
				[FirstName] 	= 	P.[FirstName],
				[MiddleInitial] = 	LEFT(P.[MiddleName],1),  --BSG
				[Sex] 			= 	P.[eeGenderID],
				[DateofBirth] 	= 	P.[DateofBirth],
				[DateofHire] 	= 	P.[HireDate],
				[Address] 		= 	P.[Address] + ' ' + ISNULL(P.[Address2], ' '),
				[City] 			= 	P.[City],
				[State] 		= 	P.[State],
				[Zip] 			= 	P.[Zip]
		FROM	DataOutNISDC25CriticalIllnessEmp AS DO
		INNER JOIN PersonsCampus AS P	
			ON 	P.[mapJobsID] 	= 	DO.[mapJobsID]
			AND	P.[MapperID] 	= 	DO.[MapperID]
		WHERE	DO.[mapJobsID]	=	@intJobsID
			AND	ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		
		
		UPDATE	DO
		SET		[EmployeeSSN] 				= 	P.[SSN],
				[DependentLastName] 		= 	D.[LastName],
				[DependentFirstName] 		= 	D.[FirstName],
				[DependentMiddleInitial] 	= 	LEFT(D.[MiddleName],1), --BSG
				[DependentSex] 				= 	D.[eeGenderID],
				[DependentDateofBirth] 		= 	D.[DateofBirth],
				[DependentSSN] 				= 	D.[SSN]
		FROM	DataOutNISDC25CriticalIllnessDep AS DO
		INNER JOIN PersonsCampus AS P		
			ON 	P.[mapJobsID] 	= 	DO.[mapJobsID]
			AND	P.[MapperID] 	= 	DO.[PersonsMapperID]
		INNER JOIN DependentsCampus AS D	
			ON 	D.[mapJobsID] 	= 	DO.[mapJobsID]
			AND	D.[MapperID] 	= 	DO.[MapperID]
		WHERE	DO.[mapJobsID]	= @intJobsID
			AND	ISNULL(DO.[ActionFlag], '') LIKE 'T%'
		
		/*********************************************************************************************
				TD# 2974 - Update Termination Logic in Termination Date field.
				TD# 3068 - Update Termination Logic to subtract 1 day from CoverageBeginDate
		*********************************************************************************************/
		SET @varLogMsg = 'Update Termination Date'
		
		Update DO
		SET		TerminationDate		=	ISNULL(convert(varchar,PC.[CoverageEndDate],112),convert(varchar,DATEADD(day,-1,PC.[CoverageBeginDate]),112))
		From DataOutNISDC25CriticalIllnessEmp DO 
		INNER JOIN PersonCoverage50 AS PC		
			ON 	PC.[mapJobsID]		= 	DO.[mapJobsID]
			AND	PC.[PersonsID]		= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD			
			ON 	PROD.[EmployersID]	= 	PC.[EmployersID]
			AND	PROD.[ProductsID]	= 	PC.[ProductsID]
			AND PROD.[EmployerKey]	=	'26'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]	= 	PC.[EmployersID]
			AND	OPT.[ProductsID]	= 	PC.[ProductsID]
			AND OPT.[OptionsID]		= 	PC.[OptionsID]
		WHERE	DO.[mapJobsID]		=	@intJobsID 
			AND	ISNULL(DO.[ActionFlag], '') LIKE 'T%'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send term'

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutNISDC25CriticalIllnessEmp',
									@vcColumnName	= 'TerminationDate',
									@intTimeOrDays	= 1
		
		
		UPDATE	DOD
		SET		[ErrorFlag]		=	DOE.[ErrorFlag]
		FROM	DataOutNISDC25CriticalIllnessDep AS DOD
		INNER JOIN DataOutNISDC25CriticalIllnessEmp AS DOE	
			ON	DOE.[mapJobsID]	= 	DOD.[mapJobsID]
			AND	DOE.[PersonsID]	=	DOD.[PersonsID]
			AND	DOE.[ErrorFlag] IS	NOT NULL
		WHERE	DOD.[mapJobsID] =	@intJobsID
			AND	DOD.[ErrorFlag] IS	NULL
		
		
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
FROM	DataOutNISDC25CriticalIllnessEmp AS D
WHERE	[mapJobsID]		= @intJobsID
	AND	[ActionFlag]	IS NOT NULL

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET @varLogMsg = 'Term add-back Formatting'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'EmployeeSSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'Premium', 	'.', '', 0
--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'AnnualSalary','.', '', 0
EXEC sp_br_RoundToWholeNumber	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'AnnualSalary'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'DateofBirth',			112, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'DateofHire',			112, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'DateofFirstDeduction',112, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'RequestedEffDate',	112, 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'DateSigned',			112, 0
EXEC sp_br_ChangeDateFormat		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessEmp', 'TerminationDate',		112, 0  

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessDep', 'EmployeeSSN',	'-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessDep', 'DependentSSN','-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC25CriticalIllnessDep', 'DependentDateofBirth',112, 0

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
