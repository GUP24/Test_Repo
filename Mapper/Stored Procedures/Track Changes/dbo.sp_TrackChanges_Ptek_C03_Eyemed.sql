CREATE PROCEDURE stage.sp_TrackChanges_Ptek_C03_Eyemed
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Weekly SBS COBRA New Hires Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	2/7/2003

History:	Christopher Richards	2/7/2003	Created

			Richard W Collins		09/15/2005	Modified
			TD #170 (BAEDI):
			Terminations shall be sent until the term date passes and then drop off the file
			

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_C10_MGM	24, 246, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varValue	varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 29
	SET @intJobsID 				= 342
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= '',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
--		Set Coverage End Date for termed records
**********************************************************************************************/
SET		@varValue = CAST(GETDATE() as varchar)

exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutPtekC03EyemedDetail',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'BenefitTermDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '1',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 999
							
exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutPtekC03EyemedDetail',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'BenefitTermDate',
							@intCoverageDate		= 2,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '1',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 999

-- Fix the RelationCode for Term records added back in
	UPDATE 	DO
	SET	RelationshipCode = CASE ISNULL(D.eeDependentRelationID, -99)
					WHEN -99 THEN 'H'
					WHEN 1 THEN 'S'
					WHEN 2 THEN 'C'
					ELSE 'O'
				   END
	FROM DataOutPtekC03EyemedDetail DO
	LEFT OUTER JOIN Persons45 P on P.PersonsID = DO.PersonsID
	LEFT OUTER JOIN Dependents45 D on D.DependentsID = DO.DependentsID

/**********************************************************************************************	

		Richard W Collins		09/15/2005		TD #170 (BAEDI)
		Terminations shall be sent until the term date passes and then drop off the file
		
**********************************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] = '30'
FROM	DataOutPtekC03EyemedDetail DO
		INNER JOIN ArchiveDataOutPtekC03EyemedDetail ADO 	On	DO.[mapJobsID] 					= ADO.[mapJobsID]
															AND	DO.[PersonsMapperID] 			= ADO.[PersonsMapperID]
															AND	ISNULL(DO.[BenefitTermDate],'') = ISNULL(ADO.[BenefitTermDate],'')
WHERE	DO.[mapJobsID] = @intJobsID
AND		Cast(left(DO.[BenefitTermDate],2) + '-' + substring(DO.[BenefitTermDate],3,2) + '-' + right(DO.[BenefitTermDate],4) as datetime) < dateadd(d,-1,getdate())
AND		DO.[BenefitTermDate] IS NOT NULL





	
/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive 	= 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
