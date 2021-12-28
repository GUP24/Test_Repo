CREATE PROCEDURE stage.sp_TrackChanges_Sapient_P02_SemiMonthly_Payroll
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Weekly Payroll Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			08/26/2002

History:	Chris Richards		1/9/2004	Delete Termd Records

			Thuy Bui			01/25/2005	How long should the terminated members remain on the file?
											1 Once
			
			Thuy Bui			02/25/2005	Use current intFileLoadLogID not the one from archive
											This file sends D codes in the 7th column whenever the 
											coverage ends, product or option changes or the deduction amount changes.  

			Thuy Bui			04/22/2005	If the Product has ended set to D  
											If the Option = Opt Out 
												and the product is not medical set to D 
												For Medical Product 
													If the Option = Opt Out then set to 0  
													If the Medical Option changes send a D for the termed deduction code 
													and a 0 the new deduction code.

			Thuy Bui			06/28/2005	Flag the Change Records with a C s/ not use ActionFlag as a join
			
			R. Collins			08/04/2005	Rewritten as Sapient P01 per TD #4539
			
			R. Collins			12/01/2005	TD #304 - Fix logic for New employees deduction opt out records.
Notes:		

Sample:

exec 	sp_TrackChanges_Sapient_P02_SemiMonthly_Payroll 18, 231, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

/*

DECLARE @intEmployersID		int
DECLARE @intJobsID			int
DECLARE @intTestMode		int
DECLARE @intFileLoadLogID	int

SET		@intEmployersID 	= 18
SET		@intJobsID 			= 231
SET		@intTestMode 		= 1
SET		@intFileLoadLogID	= -1

*/



/*********************************************
	Execute change tracking, add back terms
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= ' AND A.[ProductsID] = B.[ProductsID] ',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0,
									@varMapperID		= 'PersonsMapperID'
											

/**********************************************************************************************	
	Set Coverage End Date for termed records
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)

EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '1',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
							
							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '2',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '6',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'

							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '13',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
							
							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '14',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
							
/*							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '16',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
*/							
							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '18',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
							
							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '19',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
							
							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '20',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
							
							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '21',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
							
							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '22',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
							
							
EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutSapientP02SemiMonthlyPayroll',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '45',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '50',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@varDOMapperID			= 'PersonsMapperID'
							
							
/**********************************************************************************************	
		Send Terms Once
**********************************************************************************************/
							
EXEC sp_br_DoNotSendTerm	@intJobsID,
							@vcTableName	= 'DataOutSapientP02SemiMonthlyPayroll',
							@vcColumnName	= 'CoverageEndDate',
							@intTimeOrDays	= 1,
							@varMapperID	= 'PersonsMapperID'

														
/******************************************************************
	If the Employee Person Status ID changes from 14 (Active) to 4, or 10 (LOA, LOA with Pay) 
	and the deduction amounts change, these change records are NOT to be included in the file
	Set Error flag = 1
	
	REMOVED Per TD #4378
******************************************************************/
/*
UPDATE	DO
SET		DO.[ErrorFlag] = '1'
FROM	DataOutSapientP01WeeklyPayroll AS DO
		INNER JOIN 	ArchiveDataOutSapientP01WeeklyPayroll AS ADO	
		ON 	DO.[mapJobsID] 			= ADO.[mapJobsID]
		AND DO.[PersonsMapperID] 	= ADO.[PersonsMapperID]
		AND DO.[ProductsID] 		= ADO.[ProductsID]
WHERE	DO.[mapJobsID] 			= @intJobsID
AND		DO.[ActionFlag] 		= 'C'
AND		DO.[eePersonStatusID] 	in ('4','10')
AND		ADO.[eePersonStatusID] 	= '14'
AND		DO.[DeductionAmount] 	!= ADO.[DeductionAmount]
AND		(
			(CAST(ADO.[eePersonStatusID] AS int) != CAST(DO.[eePersonStatusID] AS int)) AND
			(ADO.DeductionAmount != DO.DeductionAmount) AND
			(ADO.DeductionCode = DO.DeductionCode)
		)
*/

/******************************************
	Remove any Product 16 records added back as termed as these are combined with Product 14 and not shown.
******************************************/
UPDATE		DO
SET			DO.[ErrorFlag] = '10'
FROM		DataOutSapientP02SemiMonthlyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'T' 
AND			DO.[ProductsID]		= '16'


/******************************************
	Update S3 Code to D for all termed Products except Medical
******************************************/

UPDATE		DO
SET			DO.[S3Code] = 'D'
FROM		DataOutSapientP02SemiMonthlyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'T' 
AND			DO.[ProductsID]		!= '1'


/******************************************
	Update S3 Code to 0 for all Medical Terms
******************************************/
UPDATE		DO
SET			DO.[S3Code] = '0'
FROM		DataOutSapientP02SemiMonthlyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'T'
AND			DO.[ProductsID]		= '1'


/******************************************
	Update S3 Code to D for all opt-out Products except Medical
******************************************/

UPDATE		DO
SET			DO.[S3Code] = 'D'
FROM		DataOutSapientP02SemiMonthlyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'C'
AND			DO.[OptionsID]		= '99'
AND			DO.[ProductsID]		!= '1'

/******************************************
	Update S3 Code to 0 for opt-out Medical
******************************************/

UPDATE		DO
SET			DO.[S3Code] = '0'
FROM		DataOutSapientP02SemiMonthlyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'C' 
AND			DO.[OptionsID]		= '99'
AND			DO.[ProductsID]		= '1'


/******************************************
	TD #304
	Error out any Newly Hired opt out deduction records
	Sapient does not want to see a new hire who opts out of 
	coverage prior to the 1st file.
******************************************/
UPDATE		DO
SET			DO.[ErrorFlag] = '20'
FROM		DataOutSapientP02SemiMonthlyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'N' 
AND			DO.[OptionsID]		= '99'





IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
