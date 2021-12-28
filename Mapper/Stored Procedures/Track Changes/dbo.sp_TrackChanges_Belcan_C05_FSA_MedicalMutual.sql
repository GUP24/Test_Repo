CREATE PROCEDURE stage.sp_TrackChanges_Belcan_C05_FSA_MedicalMutual    
        (     
         @intEmployersID  as int,    
         @intJobsID    as int,    
         @intTestMode   as int,    
         @intFileLoadLogID as int    
        )    
    
AS    
    
    
/******************************************************************    
Purpose : This Proc will Track the Changes between the BiWeekly Health Plans Files    
    
    
Inputs  :   EmployersID    
   JobID    
      
Returns :   None    
    
Authors : Hung Bui   11/11/2002    
    
History: Hung Bui   11/11/2002  Created    
   Hung Bui   08/05/2003  Modified    
            Correct logic error for erring out    
            records w/ coverageenddate <= coveragebegindate    
   Thuy Bui   09/03/2003  Modified    
            1. Set ErrorFlag = Null when adding back term record    
            2. Use sp_br_ArchiveDataOut to add back err records    
            3. Modified logic for Flag people that were termd more     
             than 2 months ago    
   Thuy Bui   09/08/2003  Modified    
            Added CoverageEndDate19 & CoverageEndDate20 columns    
   Thuy Bui   01/21/2004  Modified    
            1) Please remove all the employees who were terminated     
            in 2003 from this interface (Per Nuchada)    
  Jason Carden  9/30/2005  Modified per TD#247:   
         Included DependentFSABenefitTerminationDate in same query.  
    
Notes:      
    
Sample:    
    
exec  sp_TrackChanges_Belcan_C05_FSA_MedicalMutual 26, 261, 1, -1    
*******************************************************************/    
    
DECLARE @intError   int    
DECLARE @varMessage   varchar(255)    
DECLARE @varSPName   varchar(50)    
    
DECLARE @intBaseTranCount int    
DECLARE @intRecordID   int    
    
DECLARE @dtProductPlanStartDate19 datetime    
DECLARE @dtProductPlanStartDate20 datetime    
    
/*    
 DECLARE @intEmployersID  int    
 DECLARE @intJobsID   int    
 DECLARE @intTestMode   int    
 DECLARE @intFileLoadLogID int    
 SET  @intEmployersID  = 26    
 SET  @intJobsID    = 261    
 SET  @intTestMode   = 1    
 SET  @intFileLoadLogID = -1    
*/    
    
--Get the base TranCount    
SET @intBaseTranCount = @@TRANCOUNT    
    
    
/*********************************************    
--Flag the New Records with a N    
*********************************************/    
EXEC sp_Change_Mark_New_Records  @intEmployersID,     
         @intJobsID,     
         @vcAdditionalClause = '',    
         @intAddBackTerm  = 1,    
         @intAddBackChange = 0    
    
    
/*********************************************    
--Flag the Termed Records with a T    
*********************************************/    
/*    
INSERT INTO DataOutBelcanC05FSAMedicalMutual    
    
SELECT    
  ADO.[mapEmployersID],    
  ADO.[mapJobsID],    
  ADO.[mapFileLoadLogID],    
  -- [RecordID],    
  ADO.[PersonsID],    
  ADO.[PersonsMapperID],    
  ADO.[DependentsMapperID],    
  ADO.[MapperID],    
  ADO.[RecordSource],    
  ADO.[FSAOptionsID],    
  ADO.[DepFSAOptionsID],    
  ADO.[EmployeeNumber],    
  ADO.[SSN],    
  ADO.[SalaryType],    
  ADO.[EmployerLocationName],    
  ADO.[LastName],    
  ADO.[FirstName],    
  ADO.[MiddleName],    
  ADO.[Address],    
  ADO.[City],    
  ADO.[State],    
  ADO.[Zip],    
  ADO.[eeMaritalStatusID],    
  ADO.[eeGenderID],    
  ADO.[DateOfBirth],    
  ADO.[HireDate],    
  ADO.[TaxStatus],    
  ADO.[Allowances],    
  ADO.[BaseRate],    
  ADO.[UnReimbursedMedicalFSA],    
  ADO.[DependentFSA],    
  ADO.[PremiumAmount],    
  ADO.[CoverageBeginDate],    
  ADO.[CoverageEndDate],    
  ADO.[TerminationDate],    
  ADO.[ZipCodeExtension],    
  ADO.[Address2],    
  Null,    
  'T'    
FROM ArchiveDataOutBelcanC05FSAMedicalMutual AS ADO    
  LEFT JOIN DataOutBelcanC05FSAMedicalMutual AS DO    

   ON ADO.[mapJobsID] = DO.[mapJobsID]     
   AND ADO.[MapperID] = DO.[MapperID]     
WHERE ADO.[mapJobsID] = @intJobsID    
AND  DO.[MapperID] IS NULL    
*/    
    
    
/**********************************************************************************************     
--  Update Coverage End Date    
**********************************************************************************************/    
/*    
UPDATE  DO    
SET  [CoverageEndDate] = DATEADD(dd, -1, PC.[CoverageBeginDate])    
FROM DataOutBelcanC05FSAMedicalMutual DO    
  INNER JOIN PersonCoverage45 AS PC    
   ON DO.[PersonsID] = PC.[PersonsID]    
  INNER JOIN camProducts AS PROD    
   ON PROD.[ProductsID] = PC.[ProductsID]    
WHERE  DO.mapJobsID = @intJobsID    
AND  DO.[ActionFlag] = 'T'    
AND  CAST(PROD.EmployerKey AS int) = 19        -- 19 == FSA Medical    
AND  DO.[FSAOptionsID] != PC.[OptionsID]    
AND  PC.[CoverageBeginDate] IS NOT NULL    
    
    
UPDATE  DO    
SET  [CoverageEndDate] = DATEADD(dd, -1, PC.[CoverageBeginDate])    
FROM DataOutBelcanC05FSAMedicalMutual DO    
  INNER JOIN PersonCoverage45 AS PC    
   ON DO.[PersonsID] = PC.[PersonsID]    
  INNER JOIN camProducts AS PROD    
   ON PROD.[ProductsID] = PC.[ProductsID]    
WHERE  DO.mapJobsID = @intJobsID    
AND  DO.[ActionFlag] = 'T'    
AND  CAST(PROD.EmployerKey AS int) = 20        -- 20 == Dependent FSA     
AND  DO.[DepFSAOptionsID] != PC.[OptionsID]    
AND  PC.[CoverageBeginDate] IS NOT NULL    
*/    
DECLARE @varValue varchar(255)    
SET  @varValue = CAST(GETDATE() as varchar)    
    
EXEC  sp_TC_StampTermDate   @intEmployersID   = @intEmployersID,     
         @intJobsID     = @intJobsID,    
         @varTableName   = 'DataOutBelcanC05FSAMedicalMutual',    
         @varActionFlag   = 'T',    
         @varDOFieldName   = 'CoverageEndDate',    
         @intCoverageDate  = 1,    
         @varCampusVersionTable = '45',    
         @varDateMinus1Day  = 'CoverageBeginDate',    
         @varProductEmployerKey = '19',    
         @varDateForNulls  = @varValue,    
         @intConvertDateFormat = 10    
    
    
EXEC  sp_TC_StampTermDate   @intEmployersID   = @intEmployersID,     
         @intJobsID     = @intJobsID,    
         @varTableName   = 'DataOutBelcanC05FSAMedicalMutual',    
         @varActionFlag   = 'T',    
         @varDOFieldName   = 'DependentFSABenefitTerminationDate',    
         @intCoverageDate  = 1,    
         @varCampusVersionTable = '45',    
         @varDateMinus1Day  = 'CoverageBeginDate',    
         @varProductEmployerKey = '20',    
         @varDateForNulls  = @varValue,    
         @intConvertDateFormat = 10    
    
 
/**************************************
	Update Coverage end dates for opt out of product 19
*************************************/
UPDATE	DO
SET		[CoverageEndDate] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate])),
		[CoverageBeginDate] = ADO.[CoverageBeginDate],
		[MedicalFSAAnnualGoalAmount] = ADO.[MedicalFSAAnnualGoalAmount]
FROM	DataOutBelcanC05FSAMedicalMutual DO
		INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutual ADO
				ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
				AND		ADO.[PersonsID]		=		DO.[PersonsID]
		INNER JOIN PersonCoverage45 AS PC
				ON 		PC.[mapJobsID] 		= 		DO.[mapJobsID]
				AND 	PC.[PersonsID] 		= 		DO.[PersonsID]
		INNER JOIN camProducts AS PROD
				ON 		PROD.[ProductsID] 	= 		PC.[ProductsID]
				AND		PROD.[EmployerKey]	=		'19'
		INNER JOIN camOptions AS OPT
				ON 		OPT.[ProductsID] 	= 		PC.[ProductsID]
				AND 	OPT.[OptionsID] 	= 		PC.[OptionsID]
				AND		OPT.[OptOutFlag]	=		1
WHERE	DO.[mapJobsID] = @intJobsID

				
   
/**************************************
	Update Coverage end dates for opt out of product 20
*************************************/
UPDATE	DO
SET		[DependentFSABenefitTerminationDate] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate])),
		[DependentFSABenefitEffectiveDate] = ADO.[CoverageBeginDate],
		[DependentFSAAnnualGoalAmount] = ADO.[DependentFSAAnnualGoalAmount]
FROM	DataOutBelcanC05FSAMedicalMutual DO
		INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutual ADO
				ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
				AND		ADO.[PersonsID]		=		DO.[PersonsID]
		INNER JOIN PersonCoverage45 AS PC
				ON 		PC.[mapJobsID] 		= 		DO.[mapJobsID]
				AND 	PC.[PersonsID] 		= 		DO.[PersonsID]
		INNER JOIN camProducts AS PROD
				ON 		PROD.[ProductsID] 	= 		PC.[ProductsID]
				AND		PROD.[EmployerKey]	=		'20'
		INNER JOIN camOptions AS OPT
				ON 		OPT.[ProductsID] 	= 		PC.[ProductsID]
				AND 	OPT.[OptionsID] 	= 		PC.[OptionsID]
				AND		OPT.[OptOutFlag]	=		1
WHERE	DO.[mapJobsID] = @intJobsID


-- CHANGE DATE FORMAT  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageEndDate',  10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitTerminationDate',  10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DateOfBirth',   10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'HireDate',   10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageBeginDate', 10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'TerminationDate',  10  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitEffectiveDate',  10  
  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DateOfBirth',   '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'HireDate',    '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageBeginDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'TerminationDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitEffectiveDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'CoverageEndDate',  '-', ''  
EXEC sp_br_ReplaceField   @intEmployersID, @intJobsID, 'DataOutBelcanC05FSAMedicalMutual', 'DependentFSABenefitTerminationDate',  '-', ''  
  
    
/**********************************************************************************************     
    Modified 9/30/2005 per TD#247: Included DependentFSABenefitTerminationDate in same query.  
  If CoverageEndDateFlag and DependentFSABenefitTerminationDate are BOTH greater than 60  
  then error out (ErrorFlag = 1).  
**********************************************************************************************/    
UPDATE  DO    
SET  ErrorFlag = 1    
FROM DataOutBelcanC05FSAMedicalMutual DO    
  INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutualHistory ADOH    
   ON  DO.[mapJobsID]       = ADOH.[mapJobsID]    
   AND DO.[MapperID]       = ADOH.[MapperID]    
   AND ISNULL(DO.[CoverageEndDate], '')  = ISNULL(ADOH.[CoverageEndDate], '')   
   AND ISNULL(DO.[DependentFSABenefitTerminationDate], '')  = ISNULL(ADOH.[DependentFSABenefitTerminationDate], '')   
WHERE  DO.[mapJobsID] = @intJobsID    
AND  DO.[ErrorFlag] IS NULL    
AND  DO.[ActionFlag] = 'T'    
AND  ADOH.[ActionFlag] = 'T'    
AND  DATEDIFF(     
     d,     
     CAST((SUBSTRING(DO.[CoverageEndDate], 1, 2) + '/' + SUBSTRING(DO.[CoverageEndDate], 3, 2) + '/' + SUBSTRING(DO.[CoverageEndDate], 5, 2)) AS datetime),     
     GetDate()    
    ) >= 60    
AND  DATEDIFF(     
     d,     
     CAST((SUBSTRING(DO.[DependentFSABenefitTerminationDate], 1, 2) + '/' + SUBSTRING(DO.[DependentFSABenefitTerminationDate], 3, 2) + '/' + SUBSTRING(DO.[DependentFSABenefitTerminationDate], 5, 2)) AS datetime),     
     GetDate()    
    ) >= 60     
  
    
/**********************************************************************************************     
  Modified 9/30/2005 per TD#247: Included DependentFSABenefitTerminationDate in same query.  
  Err the records where BOTH CoverageEndDate AND DependentFSABenefitTerminationDate are  
  before or equal to the coverage begin date  
**********************************************************************************************/    
UPDATE DO    
SET  ErrorFlag = 2    
FROM DataOutBelcanC05FSAMedicalMutual DO    
WHERE DO.mapJobsID = @intJobsID    
AND  DO.ErrorFlag IS NULL    
AND  (    
  DATEDIFF(d, CAST((SUBSTRING(DO.[CoverageEndDate], 1, 2) + '/' + SUBSTRING(DO.[CoverageEndDate], 3, 2) + '/' + SUBSTRING(DO.[CoverageEndDate], 5, 2)) AS datetime), CAST((SUBSTRING(DO.[CoverageBeginDate], 1, 2) + '/' + SUBSTRING(DO.[CoverageBeginDate], 3,
 2) + '/' + SUBSTRING(DO.[CoverageBeginDate], 5, 2)) AS datetime)) >= 0    
  AND DO.CoverageBeginDate IS NOT NULL    
  AND DO.CoverageEndDate IS NOT NULL    
  )    
AND  (    
  DATEDIFF(d, CAST((SUBSTRING(DO.[DependentFSABenefitTerminationDate], 1, 2) + '/' + SUBSTRING(DO.[DependentFSABenefitTerminationDate], 3, 2) + '/' + SUBSTRING(DO.[DependentFSABenefitTerminationDate], 5, 2)) AS datetime), CAST((SUBSTRING(DO.[CoverageBeginDate], 1, 2) + '/' + SUBSTRING(DO.[CoverageBeginDate], 3, 2) + '/' + SUBSTRING(DO.[CoverageBeginDate], 5, 2)) AS datetime)) >= 0    
  AND DO.[DependentFSABenefitEffectiveDate] IS NOT NULL    
  AND DO.[DependentFSABenefitTerminationDate] IS NOT NULL    
  )  
    
    
/**********************************************************************************************     
    Modified 9/30/2005 per TD#247: Included DependentFSABenefitTerminationDate in same query.   
  Err the records that sent as new more than once. How does that happened?    
**********************************************************************************************/    
UPDATE  DO    
SET  ErrorFlag = 3    
FROM DataOutBelcanC05FSAMedicalMutual DO    
  INNER JOIN ArchiveDataOutBelcanC05FSAMedicalMutualHistory ADOH    
   ON  DO.[mapJobsID]       = ADOH.[mapJobsID]    
   AND DO.[MapperID]       = ADOH.[MapperID]    
   AND ISNULL(DO.[CoverageBeginDate], '')  = ISNULL(ADOH.[CoverageBeginDate], '')  
   AND ISNULL(DO.[DependentFSABenefitEffectiveDate], '')  = ISNULL(ADOH.[DependentFSABenefitEffectiveDate], '')    
WHERE  DO.[mapJobsID] = @intJobsID    
AND DO.[ErrorFlag] IS NULL    
AND  DO.[ActionFlag] = 'N'    
AND  ADOH.[ActionFlag] = 'N'    
    
    
/**********************************************************************************************     
  Err the records that were termed in 2003    
**********************************************************************************************/    
SELECT @dtProductPlanStartDate19 = [ProductPlanStartDate]    
FROM camProducts    
WHERE [EmployerKey] = '19'    
    
    
SELECT @dtProductPlanStartDate20 = [ProductPlanStartDate]    
FROM camProducts    
WHERE [EmployerKey] = '20'    
    
    
UPDATE  DO    
SET  [ErrorFlag] = 4      
FROM DataOutBelcanC05FSAMedicalMutual AS DO    
WHERE  DO.[mapJobsID] = @intJobsID    
AND  DO.[ErrorFlag] IS NULL    
AND  (CAST((SUBSTRING(DO.[CoverageEndDate], 1, 2) + '/' + SUBSTRING(DO.[CoverageEndDate], 3, 2) + '/' + SUBSTRING(DO.[CoverageEndDate], 5, 2)) AS datetime) < @dtProductPlanStartDate19)    
AND  (CAST((SUBSTRING(DO.[DependentFSABenefitTerminationDate], 1, 2) + '/' + SUBSTRING(DO.[DependentFSABenefitTerminationDate], 3, 2) + '/' + SUBSTRING(DO.[DependentFSABenefitTerminationDate], 5, 2)) AS datetime) < @dtProductPlanStartDate20)    
    
/*    
UPDATE  DO    
SET  [ErrorFlag] = 5    
FROM DataOutBelcanC05FSAMedicalMutual AS DO    
WHERE  DO.[mapJobsID] = @intJobsID    
AND  DO.[ErrorFlag] IS NULL    
AND  (CAST((SUBSTRING(DO.[DependentFSABenefitTerminationDate], 1, 2) + '/' + SUBSTRING(DO.[DependentFSABenefitTerminationDate], 3, 2) + '/' + SUBSTRING(DO.[DependentFSABenefitTerminationDate], 5, 2)) AS datetime) < @dtProductPlanStartDate20)    
  */  
    
/**********************************************************************************************     
**********************************************************************************************     
**********************************************************************************************     
--    Log the Changes if we are not running in Test Mode    
**********************************************************************************************     
**********************************************************************************************     
**********************************************************************************************/    
EXEC dbo.sp_br_ArchiveDataOut @intEmployersID,     
        @intJobsID,    
        @intTestMode,    
        1,    
        1    
    
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
    
  GOTO ERRORHANDLER    
 END    
    
RETURN    
    
ERRORHANDLER:    
 /**********************************************************************************************     
 --  ROLL BACK the Transaction    
 **********************************************************************************************/    
 IF @@TRANCOUNT > @intBaseTranCount    
  ROLLBACK TRANSACTION    
      
 --Get the SP name    
 SELECT @varSPName = object_name(@@procid)    
    
 -- Store the Error Message in the var    
 SELECT @varMessage =     
  CASE @intError    
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'    
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'    
   WHEN 3 THEN 'Error There was a Problem populating the ArchiveDataOutBelcanC05FSAMedicalMutualHistory Tables'    
   WHEN 4 THEN 'Error There was a Problem deleting the ArchiveDataOutBelcanC05FSAMedicalMutual Tables'    
   WHEN 5 THEN 'Error There was a Problem populating the ArchiveDataOutBelcanC05FSAMedicalMutual Tables'    
  END    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
 RAISERROR(@varMessage, 16, 1)    
    
 RETURN    
    
  
  





go
dba.stagetodbo
go
