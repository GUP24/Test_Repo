create procedure stage.sp_JobLogic_Orion_C04_Humana_FSA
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Orion Campus** to **Humana**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				11/19/2006
		
			Gopala				01/18/2007	Modified per TD #1887
								Added additional logic to map BenefitTerminationReason

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 95
SET		@intJobsID 			= 977
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Orion_C04_Humana_FSA]	@intEmployersID, 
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

	SET 	@intEmployersID		= 95
	SET		@intJobsID 			= 977
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Orion_C04_Humana_FSA'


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
		Group ID
*************************************************************************/
SET @varLogMsg = 'Mapping GroupID'
UPDATE	DO
SET		[GroupID] = 
			CASE 
				WHEN DO.ProductBAFFCode IN ('19','20') AND OPT.[EmployerKey] IN ('10','15') 
						AND COV.EmployerKey IN ('A','B','C','D','E','J','K','L','M') THEN '236106'
				WHEN DO.ProductBAFFCode IN ('19','20') AND OPT.[EmployerKey] IN ('10','15') 
						AND COV.EmployerKey IN ('F','G','H','I') THEN '629060'
				WHEN DO.ProductBAFFCode IN ('19','20') AND OPT.[EmployerKey] IN ('20','25') 
						THEN '629060'
				WHEN DO.ProductBAFFCode IN ('19','20') AND OPT.[EmployerKey] IN ('99') 
						THEN '629060'
			END
FROM 	DataOutOrionC04HumanaFSA AS DO
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 	= 	DO.[mapEmployersID]
						AND	PC.[PersonsID] 				= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
						AND PROD.[EmployerKey] 			IN ('1')
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
						AND	OPT.[ProductsID]			= 	PC.[ProductsID]
						AND OPT.[OptionsID] 			= 	PC.[OptionsID]
						AND OPT.[EmployerKey]			IN ('10','15','20','25','99')
				INNER JOIN PersonOrgValue50 AS POV	ON 	POV.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	POV.[EmployersID]		=	DO.[mapEmployersID]
													AND POV.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COV ON COV.[EmployersID]		=	DO.[mapEmployersID]
													AND	COV.[OrgFieldID]		=	POV.[OrgField5ID]
WHERE	DO.[mapJobsID] = @intJobsID 

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Benefit ID
*************************************************************************/
SET @varLogMsg = 'Mapping BenefitID'
UPDATE	DO
SET		[BenefitID] = 
			CASE 
				WHEN DO.ProductBAFFCode IN ('19') AND OPT.[EmployerKey] IN ('10','15') 
						AND COV.EmployerKey IN ('A','B','C','D','E','J','K','L','M') THEN '001'
				WHEN DO.ProductBAFFCode IN ('20') AND OPT.[EmployerKey] IN ('10','15') 
						AND COV.EmployerKey IN ('A','B','C','D','E','J','K','L','M') THEN '002'
						
				WHEN DO.ProductBAFFCode IN ('19') AND OPT.[EmployerKey] IN ('10','15') 
						AND COV.EmployerKey IN ('F','G','H','I') THEN '50FSH00001'
				WHEN DO.ProductBAFFCode IN ('20') AND OPT.[EmployerKey] IN ('10','15') 
						AND COV.EmployerKey IN ('F','G','H','I') THEN '51FSD00001'

				WHEN DO.ProductBAFFCode IN ('19') AND OPT.[EmployerKey] IN ('20','25') 
						 THEN '50FSH00001'
				WHEN DO.ProductBAFFCode IN ('20') AND OPT.[EmployerKey] IN ('20','25') 
						 THEN '51FSD00001'

				WHEN DO.ProductBAFFCode IN ('19') AND OPT.[EmployerKey] IN ('99') 
						 THEN '50FSH00001'
				WHEN DO.ProductBAFFCode IN ('20') AND OPT.[EmployerKey] IN ('99') 
						 THEN '51FSD00001'
			END
FROM 	DataOutOrionC04HumanaFSA AS DO
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 	= 	DO.[mapEmployersID]
						AND	PC.[PersonsID] 				= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
						AND PROD.[EmployerKey] 			IN ('1')
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
						AND	OPT.[ProductsID]			= 	PC.[ProductsID]
						AND OPT.[OptionsID] 			= 	PC.[OptionsID]
						AND OPT.[EmployerKey]			IN ('10','15','20','25','99')
				INNER JOIN PersonOrgValue50 AS POV	ON 	POV.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	POV.[EmployersID]		=	DO.[mapEmployersID]
													AND POV.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COV ON COV.[EmployersID]		=	DO.[mapEmployersID]
													AND	COV.[OrgFieldID]		=	POV.[OrgField5ID]
WHERE	DO.[mapJobsID] = @intJobsID 

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Category ID
*************************************************************************/
SET @varLogMsg = 'Mapping CategoryID'
UPDATE	DO 
SET		[CategoryID] = car.[FSACategoryValue]
FROM 	DataOutOrionC04HumanaFSA AS DO
				INNER JOIN Persons50 AS P	ON 		P.[mapJobsID] 				= 	DO.[mapJobsID]
						AND	P.[EmployersID]				=	DO.[mapEmployersID]
						AND P.[PersonsID] 				= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 	= 	P.[EmployersID]
						AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
						AND PROD.[EmployerKey] 			IN ('1')
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
						AND	OPT.[ProductsID]			= 	PC.[ProductsID]
						AND OPT.[OptionsID] 			= 	PC.[OptionsID]
						AND OPT.[EmployerKey]			IN ('10','15')
				INNER JOIN PersonOrgValue50 AS POV	ON 	POV.[mapJobsID] 		= 	DO.[mapJobsID]
						AND	POV.[EmployersID]			=	DO.[mapEmployersID]
						AND POV.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COV ON COV.[EmployersID]		=	DO.[mapEmployersID]
						AND	COV.[OrgFieldID]			=	POV.[OrgField5ID]
				INNER JOIN carOrionC04HumanaFSA AS car ON COV.EmployerKey 		= 	car.[OrgField5Value]
						AND car.OptionBAFFCode = '10 or 15'
						AND car.State IS NULL
				WHERE	DO.[mapJobsID] = @intJobsID 

UPDATE	DO 
SET		[CategoryID] = car.[FSACategoryValue]
FROM 	DataOutOrionC04HumanaFSA AS DO
				INNER JOIN Persons50 AS P	ON 		P.[mapJobsID] 				= 	DO.[mapJobsID]
							AND	P.[EmployersID]			=	DO.[mapEmployersID]
							AND P.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 			= 	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
							AND PC.[eeCoverageLevelsID]		IN ('1','23') 
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND PROD.[EmployerKey] 			IN ('1')
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
							AND	OPT.[ProductsID]			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
							AND OPT.[EmployerKey]			IN ('20','25')
				INNER JOIN PersonOrgValue50 AS POV	ON 	POV.[mapJobsID] 		= 	DO.[mapJobsID]
							AND	POV.[EmployersID]		=	DO.[mapEmployersID]
							AND POV.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COV ON COV.[EmployersID]		=	DO.[mapEmployersID]
							AND	COV.[OrgFieldID]		=	POV.[OrgField5ID]
				INNER JOIN carOrionC04HumanaFSA AS car ON COV.[EmployerKey] 		= 	car.[OrgField5Value]
							AND car.[OptionBAFFCode] = '20 or 25'
							AND car.[CoverageLevelID] = '1 or 23'
							AND car.[State] IS NULL
				WHERE	DO.[mapJobsID] = @intJobsID 

UPDATE	DO 
SET		[CategoryID] = car.[FSACategoryValue]
FROM 	DataOutOrionC04HumanaFSA AS DO
				INNER JOIN Persons50 AS P	ON 		P.[mapJobsID] 				= 	DO.[mapJobsID]
							AND	P.[EmployersID]			=	DO.[mapEmployersID]
							AND P.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 			= 	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
							AND PC.[eeCoverageLevelsID]		IN ('15') 
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND PROD.[EmployerKey] 			IN ('1')
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
							AND	OPT.[ProductsID]			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
							AND OPT.[EmployerKey]			IN ('20','25')
				INNER JOIN PersonOrgValue50 AS POV	ON 	POV.[mapJobsID] 		= 	DO.[mapJobsID]
							AND	POV.[EmployersID]		=	DO.[mapEmployersID]
							AND POV.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COV ON COV.[EmployersID]		=	DO.[mapEmployersID]
							AND	COV.[OrgFieldID]		=	POV.[OrgField5ID]
				INNER JOIN carOrionC04HumanaFSA AS car ON COV.[EmployerKey] 		= 	car.[OrgField5Value]
							AND car.[OptionBAFFCode] = '20 or 25'
							AND car.[CoverageLevelID] = '15'
							AND car.[State] IS NULL
				WHERE	DO.[mapJobsID] = @intJobsID 

UPDATE	DO 
SET		[CategoryID] = car.[FSACategoryValue]
FROM 	DataOutOrionC04HumanaFSA AS DO
				INNER JOIN Persons50 AS P	ON 		P.[mapJobsID] 				= 	DO.[mapJobsID]
							AND	P.[EmployersID]			=	DO.[mapEmployersID]
							AND P.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 			= 	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
							AND PC.[eeCoverageLevelsID]		IN ('1','23') 
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND PROD.[EmployerKey] 			IN ('1')
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
							AND	OPT.[ProductsID]			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
							AND OPT.[EmployerKey]			IN ('20','25')
				INNER JOIN PersonOrgValue50 AS POV	ON 	POV.[mapJobsID] 		= 	DO.[mapJobsID]
							AND	POV.[EmployersID]		=	DO.[mapEmployersID]
							AND POV.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COV ON COV.[EmployersID]		=	DO.[mapEmployersID]
							AND	COV.[OrgFieldID]		=	POV.[OrgField5ID]
				INNER JOIN carOrionC04HumanaFSA AS car ON COV.[EmployerKey] 		= 	car.[OrgField5Value]
							AND car.[OptionBAFFCode] = '20 or 25'
							AND car.[CoverageLevelID] = '1 or 23'
							AND car.State = P.State
				WHERE	DO.[mapJobsID] = @intJobsID 

UPDATE	DO 
SET		[CategoryID] = car.[FSACategoryValue]
FROM 	DataOutOrionC04HumanaFSA AS DO
				INNER JOIN Persons50 AS P	ON 		P.[mapJobsID] 				= 	DO.[mapJobsID]
							AND	P.[EmployersID]			=	DO.[mapEmployersID]
							AND P.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 			= 	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
							AND PC.[eeCoverageLevelsID]		IN ('15') 
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND PROD.[EmployerKey] 			IN ('1')
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
							AND	OPT.[ProductsID]			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
							AND OPT.[EmployerKey]			IN ('20','25')
				INNER JOIN PersonOrgValue50 AS POV	ON 	POV.[mapJobsID] 		= 	DO.[mapJobsID]
							AND	POV.[EmployersID]		=	DO.[mapEmployersID]
							AND POV.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COV ON COV.[EmployersID]		=	DO.[mapEmployersID]
							AND	COV.[OrgFieldID]		=	POV.[OrgField5ID]
				INNER JOIN carOrionC04HumanaFSA AS car ON COV.[EmployerKey] 		= 	car.[OrgField5Value]
							AND car.[OptionBAFFCode] = '20 or 25'
							AND car.[CoverageLevelID] = '15'
							AND car.State = P.State
				WHERE	DO.[mapJobsID] = @intJobsID 
--
UPDATE	DO 
SET		[CategoryID] = car.[FSACategoryValue]
FROM 	DataOutOrionC04HumanaFSA AS DO
				INNER JOIN Persons50 AS P	ON 		P.[mapJobsID] 				= 	DO.[mapJobsID]
							AND	P.[EmployersID]			=	DO.[mapEmployersID]
							AND P.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 			= 	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND PROD.[EmployerKey] 			IN ('1')
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
							AND	OPT.[ProductsID]			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
							AND OPT.[EmployerKey]			IN ('99')
				INNER JOIN PersonOrgValue50 AS POV	ON 	POV.[mapJobsID] 		= 	DO.[mapJobsID]
							AND	POV.[EmployersID]		=	DO.[mapEmployersID]
							AND POV.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COV ON COV.[EmployersID]		=	DO.[mapEmployersID]
							AND	COV.[OrgFieldID]		=	POV.[OrgField5ID]
				INNER JOIN carOrionC04HumanaFSA AS car ON COV.[EmployerKey] 		= 	car.[OrgField5Value]
							AND car.[OptionBAFFCode] = '99'
							AND car.[CoverageLevelID] = 'All'
							AND car.State is NULL
				WHERE	DO.[mapJobsID] = @intJobsID 

UPDATE	DO 
SET		[CategoryID] = car.[FSACategoryValue]
FROM 	DataOutOrionC04HumanaFSA AS DO
				INNER JOIN Persons50 AS P	ON 		P.[mapJobsID] 				= 	DO.[mapJobsID]
							AND	P.[EmployersID]			=	DO.[mapEmployersID]
							AND P.[PersonsID] 			= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[EmployersID] 			= 	P.[EmployersID]
							AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
							AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
							AND PROD.[EmployerKey] 			IN ('1')
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
							AND	OPT.[ProductsID]			= 	PC.[ProductsID]
							AND OPT.[OptionsID] 			= 	PC.[OptionsID]
							AND OPT.[EmployerKey]			IN ('99')
				INNER JOIN PersonOrgValue50 AS POV	ON 	POV.[mapJobsID] 		= 	DO.[mapJobsID]
							AND	POV.[EmployersID]		=	DO.[mapEmployersID]
							AND POV.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camOrgFieldsValues31 AS COV ON COV.[EmployersID]		=	DO.[mapEmployersID]
							AND	COV.[OrgFieldID]		=	POV.[OrgField5ID]
				INNER JOIN carOrionC04HumanaFSA AS car ON COV.[EmployerKey] 		= 	car.[OrgField5Value]
							AND car.[OptionBAFFCode] = '99'
							AND car.[CoverageLevelID] = 'All'
							AND car.State = P.State
				WHERE	DO.[mapJobsID] = @intJobsID 

--
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionC04HumanaFSA', 'SubscriberID', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionC04HumanaFSA', 'SubscriberSSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionC04HumanaFSA', 'SubscriberOldSSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionC04HumanaFSA', 'SSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionC04HumanaFSA', 'MemberID', '-', '', 0

UPDATE	DO
SET		FileCreationDate = CONVERT(varchar, GETDATE())
FROM	DataOutOrionC04HumanaFSA AS DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.FileCreationDate is NULL

UPDATE	DO
SET		FileCreationTime = CONVERT(varchar, GETDATE(),108)
FROM	DataOutOrionC04HumanaFSA AS DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.FileCreationTime is NULL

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
									@varTableName			= 'DataOutOrionC04HumanaFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'BenefitTerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112

		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutOrionC04HumanaFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'BenefitTerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112

		/**********************************************************************************************	
				Set Benefit Termination Reason based on eePersonStatusID (for Terminated records only)
		**********************************************************************************************/
									
		UPDATE	DO
		SET		[BenefitTerminationReason] 			=
				CASE
					WHEN P.eePersonStatusID IN (1,5) THEN 'TER'
					WHEN P.eePersonStatusID IN (2) THEN '816'
					WHEN P.eePersonStatusID IN (3) THEN 'RA'
					ELSE CAST(P.eePersonStatusID as varchar)
				END
		FROM	DataOutOrionC04HumanaFSA DO
				INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND P.[PersonsID] 		= 	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
				AND	DO.[ActionFlag]	=	'T'

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Termination Reason', 1																


-- TD #1887								
		UPDATE	DO
		SET		[BenefitTerminationReason] 			= 'NE'
		FROM	DataOutOrionC04HumanaFSA DO
				INNER JOIN Persons50 AS P							ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
																	AND P.[PersonsID] 			= 	DO.[PersonsID]
																	AND P.[eePersonStatusID] 	= 14
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[BenefitTerminationDate] is NOT NULL

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Termination Reason NE', 1																


		/**********************************************************************************************	
						Do not send terms DataOut Records more than once
		**********************************************************************************************/

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutOrionC04HumanaFSA',
									@vcColumnName	= 'BenefitTerminationDate',
									@intTimeOrDays	= 1
		
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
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
