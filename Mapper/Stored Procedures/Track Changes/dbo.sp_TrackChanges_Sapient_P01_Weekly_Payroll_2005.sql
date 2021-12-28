   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_TrackChanges_Sapient_P01_Weekly_Payroll]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_TrackChanges_Sapient_P01_Weekly_Payroll]
GO


CREATE PROCEDURE [dbo].[sp_TrackChanges_Sapient_P01_Weekly_Payroll]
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

Authors	:	Richard W Collins	07/22/2005

History:	Richard Collins		07/22/2005	Rewritten to match updated ISD 

			Richard Collins		07/27/2005	Per TD #4378 Remove logic for PersonStatus ID from 14 to 4,10
			
			Richard Collins		08/19/2005	Modified per TD #4539 to not send term product 16 since it is combined with product 14.
Notes:		

Sample:

exec 		sp_TrackChanges_Sapient_P01_Weekly_Payroll 18, 230, 1, -1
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
SET		@intJobsID 			= 230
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@varTableName			= 'DataOutSapientP01WeeklyPayroll',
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
							@vcTableName	= 'DataOutSapientP01WeeklyPayroll',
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
FROM		DataOutSapientP01WeeklyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'T' 
AND			DO.[ProductsID]		= '16'


/******************************************
	Update S3 Code to D for all termed Products except Medical
******************************************/

UPDATE		DO
SET			DO.[S3Code] = 'D'
FROM		DataOutSapientP01WeeklyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'T' 
AND			DO.[ProductsID]		!= '1'


/******************************************
	Update S3 Code to 0 for all Medical Terms
******************************************/
UPDATE		DO
SET			DO.[S3Code] = '0'
FROM		DataOutSapientP01WeeklyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'T'
AND			DO.[ProductsID]		= '1'


/******************************************
	Update S3 Code to D for all opt-out Products except Medical
******************************************/

UPDATE		DO
SET			DO.[S3Code] = 'D'
FROM		DataOutSapientP01WeeklyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'C' 
AND			DO.[OptionsID]		= '99'
AND			DO.[ProductsID]		!= '1'

/******************************************
	Update S3 Code to 0 for opt-out Medical
******************************************/

UPDATE		DO
SET			DO.[S3Code] = '0'
FROM		DataOutSapientP01WeeklyPayroll as DO
WHERE		DO.[mapJobsID] 		= @intJobsID
AND			DO.[ActionFlag]		= 'C' 
AND			DO.[OptionsID]		= '99'
AND			DO.[ProductsID]		= '1'




IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

