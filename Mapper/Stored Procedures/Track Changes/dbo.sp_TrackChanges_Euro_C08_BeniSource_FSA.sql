CREATE PROCEDURE stage.sp_TrackChanges_Euro_C08_BeniSource_FSA
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes for Euro C04 FSA Mediplan file


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				12/06/2003

History:	Thuy Bui				12/06/2003	Created

			Thuy Bui				01/20/2004	Modified
												@vcAdditionalClause has to include ProductBAFFCode comparision
												since there is one record for each product

Notes:		

Sample:

exec 	sp_TrackChanges_Euro_C08_BeniSource_FSA	45, 456, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varTableName		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 45
	SET @intJobsID 				= 456
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
		Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode], '''') = ISNULL(B.[ProductBAFFCode], '''') ',
									@intAddBackTerm		= 0,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Set Coverage End Date for termed records
**********************************************************************************************/
/*
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

SET	@varTableName = 'DataOutEuroC08BeniSourceFSADemo'

EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
								@intJobsID 				= @intJobsID,
								@varTableName			= @varTableName,
								@varActionFlag			= 'T',
								@varDOFieldName			= 'EmployeeTermDate19',
								@intCoverageDate		= 1,
								@varCampusVersionTable	= '50',
								@varDateMinus1Day		= 'CoverageBeginDate',
								@varProductEmployerKey	= '19',
								@varDateForNulls		= @varValue,
								@intConvertDateFormat	= 101


EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
								@intJobsID 				= @intJobsID,
								@varTableName			= @varTableName,
								@varActionFlag			= 'T',
								@varDOFieldName			= 'EmployeeTermDate20',
								@intCoverageDate		= 1,
								@varCampusVersionTable	= '50',
								@varDateMinus1Day		= 'CoverageBeginDate',
								@varProductEmployerKey	= '20',
								@varDateForNulls		= @varValue,
								@intConvertDateFormat	= 101
*/


SET	@varTableName = 'DataOutEuroC08BeniSourceFSADemo'


UPDATE	DO
SET		[EmployeeTermDate19] = PC.[CoverageEndDate]
FROM	DataOutEuroC08BeniSourceFSADemo AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[PersonsID] 	= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[EmployerKey] 	=	'19'
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployerKey] 	=	'1'
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EmployeeTermDate20] = PC.[CoverageEndDate]
FROM	DataOutEuroC08BeniSourceFSADemo AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[PersonsID] 	= 	DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[EmployerKey] 	=	'20'
			AND	PROD.[ProductsID]	=	PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployerKey] 	=	'1'
			AND	OPT.[ProductsID]	=	PC.[ProductsID]
			AND OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[EmployeeTermDate] = [dbo].[mapMaxDate](
												CAST([EmployeeTermDate19] AS datetime),
												CAST([EmployeeTermDate20] AS datetime)
												)
FROM	DataOutEuroC08BeniSourceFSADemo AS DO
WHERE	DO.[mapJobsID] = @intJobsID


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EmployeeTermDate', 	101

EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'EmployeeTermDate', 	'/', ''


/**********************************************************************************************	
		Only send termination record once
**********************************************************************************************/
/*
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutEuroC08BeniSourceFSADemo AS DO
		INNER JOIN ArchiveDataOutEuroC08BeniSourceFSADemo AS ADO
			ON 	ADO.[MapperID] 						= DO.[MapperID]
			AND	ISNULL(ADO.[EmployeeTermDate], '') 	= ISNULL(DO.[EmployeeTermDate], '')
WHERE	DO.[mapJobsID] = @intJobsID
*/

EXEC	[dbo].[sp_br_DoNotSendTerm]	@intJobsID		=	@intJobsID,
									@vcTableName	=	'DataOutEuroC08BeniSourceFSADemo',
									@vcColumnName	=	'EmployeeTermDate19',
									@intTimeOrDays	=	1


EXEC	[dbo].[sp_br_DoNotSendTerm]	@intJobsID		=	@intJobsID,
									@vcTableName	=	'DataOutEuroC08BeniSourceFSADemo',
									@vcColumnName	=	'EmployeeTermDate20',
									@intTimeOrDays	=	1


UPDATE	DOE
SET		[ErrorFlag] = 1
FROM	DataOutEuroC08BeniSourceFSAElection AS DOE
		INNER JOIN DataOutEuroC08BeniSourceFSADemo AS DOD
			ON 	DOD.[MapperID]				= 	DOE.[MapperID]
			AND	DOD.[ErrorFlag]				IS NOT NULL
			AND	DOD.[EmployeeTermDate19]	IS NOT NULL
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[ErrorFlag]	IS NULL
AND		DOE.[ProductBAFFCode] = '19'


UPDATE	DOE
SET		[ErrorFlag] = 2
FROM	DataOutEuroC08BeniSourceFSAElection AS DOE
		INNER JOIN DataOutEuroC08BeniSourceFSADemo AS DOD
			ON 	DOD.[MapperID]				= 	DOE.[MapperID]
			AND	DOD.[ErrorFlag]				IS NOT NULL
			AND	DOD.[EmployeeTermDate20]	IS NOT NULL
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[ErrorFlag]	IS NULL
AND		DOE.[ProductBAFFCode] = '20'


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem executing sp_br_ArchiveDataOut stored procedure.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
