CREATE PROCEDURE stage.sp_TrackChanges_Ptek_C01_Cigna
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

			Thuy Bui				10/13/2003	Modified
												ttweb #5116 - Send pcp information for new enrollee

			Thuy Bui				01/14/2004	Modified
												ttweb #5116 - Send pcp information for new enrollee
												added "when he/she switch from non HMO to HMO option"
			Thuy Bui				10/19/2004	Modified
												QB #120 - Send termination record twice.
			Thuy Bui				10/20/2004	Modified
												Cannot use sp_br_DoNotSendTerm because the field is not in 
												a correct date format. The code is already in the Interface sp.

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
		Set Coverage End Date for termed records
**********************************************************************************************/
SET		@varValue = CAST(GETDATE() as varchar)

exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutPtekC01CignaSubscriber',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'MedicalBenefitCancellationDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '1',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 999
							
exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutPtekC01CignaDependent',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'DependentMedicalBenefitCancellationDate',
							@intCoverageDate		= 2,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '1',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 999


/**********************************************************************************************	
		Send PCP information for new enrollee
**********************************************************************************************/
UPDATE	DO
SET		[PrimaryCarePhysician] = PC.[PCPName1]
FROM	DataOutPtekC01CignaSubscriber AS DO
		INNER JOIN PersonCoverage45 PC		ON 	PC.[PersonsID] = DO.[PersonsID]
		INNER JOIN camProducts PROD 		ON 	PROD.[ProductsID] = PC.[ProductsID]
											AND	PROD.[EmployerKey] = DO.[ProductsID]	
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'N'
AND		PROD.[EmployerKey] = '1'


UPDATE	DO
SET		[DependentPrimaryCarePhysician] = DC.[PCPName1]
FROM	DataOutPtekC01CignaDependent AS DO
			INNER JOIN PersonCoverage45 PC 		ON 	PC.[PersonsID] = DO.[PersonsID]
			INNER JOIN Dependents45 D 			ON 	D.[PersonsID] = PC.[PersonsID]
			INNER JOIN DependentCoverage45 DC	ON 	DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
												AND DC.[DependentsID] = D.[DependentsID]
			INNER JOIN camProducts PROD 		ON 	PROD.[ProductsID] = PC.[ProductsID]
												AND	PROD.[EmployerKey] = DO.[ProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'N'
AND		PROD.[EmployerKey] = '1'


UPDATE	DO
SET		[PrimaryCarePhysician] = PC.[PCPName1]
FROM	DataOutPtekC01CignaSubscriber AS DO
		INNER JOIN ArchiveDataOutPtekC01CignaSubscriber AS ADO	ON 	ADO.[MapperID] 		= 	DO.[MapperID]
																AND	ADO.[ProductsID] 	= 	DO.[ProductsID]
																AND	ADO.[OptionsID] 	!= 	DO.[OptionsID]
		INNER JOIN PersonCoverage45 					AS PC	ON 	PC.[PersonsID] 		= 	DO.[PersonsID]
		INNER JOIN camProducts 							AS PROD ON 	PROD.[ProductsID] 	= PC.[ProductsID]
																AND	PROD.[EmployerKey] 	= DO.[ProductsID]	
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '1'				-- Medical
AND		DO.[OptionsID] = 17						-- HMO


UPDATE	DO
SET		[DependentPrimaryCarePhysician] = DC.[PCPName1]
FROM	DataOutPtekC01CignaDependent AS DO
		INNER JOIN DataOutPtekC01CignaDependent 		AS ADO	ON 	ADO.[MapperID] 			= 	DO.[MapperID]
																AND	ADO.[ProductsID] 		= 	DO.[ProductsID]
																AND	ADO.[OptionsID] 		!= 	DO.[OptionsID]
			INNER JOIN PersonCoverage45 				AS PC 	ON 	PC.[PersonsID] 			= 	DO.[PersonsID]
			INNER JOIN camProducts 						AS PROD ON 	PROD.[ProductsID] 		= 	PC.[ProductsID]
																AND	PROD.[EmployerKey] 		= 	DO.[ProductsID]
			INNER JOIN Dependents45 					AS D 	ON 	D.[PersonsID] 			= 	PC.[PersonsID]
			INNER JOIN DependentCoverage45 				AS DC	ON 	DC.[DependentsID] 		= 	D.[DependentsID]
																AND DC.[PersonsCoverageID] 	= 	PC.[PersonsCoverageID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '1'				-- Medical
AND		DO.[OptionsID] = 17						-- HMO


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory			= 1,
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
