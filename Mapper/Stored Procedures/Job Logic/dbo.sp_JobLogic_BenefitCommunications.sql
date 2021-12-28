CREATE PROCEDURE [STAGE].[sp_JobLogic_BenefitCommunications]  
(  
 @intClientID  as int,  
 @intJobID  as int,  
 @intSystemID  as int,  
 @intJobRunLogID  as int,  
 @intTestMode  as int,  
 @intAuditMode  as int,  
 @intTrackChanges as int  
)  
  
AS  
  
/******************************************************************  
Purpose :  
  
Returns : None  
  
Authors : Larry Huse 10/31/16 - QC #206463
     
History : 

Notes :  
  
*******************************************************************/  

DECLARE @varMessage VARCHAR(255)                        
DECLARE @varSPName VARCHAR(50)                        
                        
DECLARE @varStoredProc VARCHAR(200)                        
DECLARE @varLogMsg  VARCHAR(500)                        
DECLARE @nDetailRecordCount INT                        
DECLARE @vcRegValue VARCHAR(255)                    
                     
DECLARE @dteCurrentDate DATETIME                      
declare @dteCurrentDateString varchar(10)
DECLARE @dteBeginDate DATETIME         
declare @dteBeginDateString varchar(10)             
DECLARE @dteEndDate DATETIME           
declare @dteEndDateString varchar(10)       
DECLARE @varChangesOnly  varchar(255)  
DECLARE @VBUseChangeView  varchar(255)    

declare @PayGroup varchar(3)    

  
BEGIN TRY  
  
SET @varSPName = object_name(@@procid)    
  
/******************************************************************                        
  Set Run Date                        
*******************************************************************/                         
SET @varLogMsg = 'Set Run Date'                         
                        
EXEC sp_mapGetDBRegValue @intClientID,                         
       @intJobID,                         
       'JobRunDate',                        
       @vcRegValue OUTPUT                        
                               
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                        
BEGIN                        
 SET @dteCurrentDateString = CONVERT(varchar(10), GetDate(), 110)       
 set @dteCurrentDate = convert(datetime,@dteCurrentDateString)
END                        
ELSE                        
BEGIN                        
 SET @dteCurrentDateString = CONVERT(varchar(10), @vcRegValue, 110)                         
 set @dteCurrentDate = convert(datetime,@dteCurrentDateString)
END                        

set @varLogMsg = @varLogMsg + ' ' + @dteCurrentDateString

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         

SET @vcRegValue = NULL                        
       
	   
/*************************************************************************  
  For full files, include terms by clearing the error code that is set in  
  sp_DataIO_Move_VolDM_to_DataIO_Policy_Change  
*************************************************************************/  
SET @varLogMsg = 'Include Terms for Full Files'  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'VBChangesOnly',  
       @varChangesOnly OUTPUT  
  
IF (@varChangesOnly = '0')  
BEGIN  
 UPDATE D  
 SET mapErrorCode = NULL  
 FROM DataIOCaseCustomizationChange D  
 WHERE D.mapJobID = @intJobID  
  AND D.mapErrorCode = 98  
  AND D.ChangeCode_PolicyLevel = 'D'  
END  
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
IF @@ERROR != 0  
 BEGIN  
  GOTO ERRORHANDLER  
 END  
  
/*************************************************************************  
Get Use Change View Flag  
*************************************************************************/  
SET @varLogMsg = 'Get Use Change View Flag'  
  
EXEC sp_mapGetDBRegValue @intClientID,       
       @intJobID,       
       'VBUseChangeView',      
       @VBUseChangeView OUTPUT      
  
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
  
IF @@ERROR != 0  
 BEGIN  
  GOTO ERRORHANDLER  
 END  	        
                      
/******************************************************************                        
  Insert into DataIOGenericBenefitCommunications                        
*******************************************************************/                        
Set @varLogMsg = 'Insert into DataIOGenericBenefitCommunications'                         
                      
                  
create table #Results
(
	ClientIdentifier varchar(255),
	EmployeeSSN varchar(255),
	EmployeeID varchar(255),
	BenefitType	varchar(255),
	DeductionType varchar(255),
	OwnerFirstName		varchar(255),
	OwnerLastName		varchar(255),
	PersonPayPeriodCost varchar(255),
	PayFrequency	varchar(255),
	CoverageEffectiveDate varchar(255),
	DeductionEffectiveDate varchar(255),
	DeductionStopDate	varchar(255),
	PolicyRelationshipCode varchar(255),
	ProductID			varchar(255)

)


                  
create table #ResultsPass2
(
	ClientIdentifier varchar(255),
	EmployeeSSN varchar(255),
	EmployeeID varchar(255),
	BenefitType	varchar(255),
	DeductionType varchar(255),
	OwnerFirstName		varchar(255),
	OwnerLastName		varchar(255),
	PersonPayPeriodCost varchar(255),
	PayFrequency	varchar(255),
	CoverageEffectiveDate varchar(255),
	DeductionEffectiveDate varchar(255),
	DeductionStopDate	varchar(255),
	ProductID			varchar(255)

)

insert into #Results
select distinct	RIGHT('0000000000' + GP.GroupID, 10)
	,D.TaxPayerID
	,case 
when D.EmployerAssignedEmployeeID is null
then D.TaxPayerID
when len(D.EmployerAssignedEmployeeID) = 0
then D.TaxPayerID
else D.EmployerAssignedEmployeeID
end
	,GP.ProductConversionValue
	,case when ChangeCode_SSNProductLevel = '0'  then '' else ChangeCode_SSNProductLevel end
	,D.OwnerFirstName
	,D.OwnerLastName
	,Case
		When D.ChangeCode_SSNProductLevel = 'D' Then '0.00' 
		Else D.BillPremiumAmount_SSNProductLevel 
	End
	,Case D.BillFrequencyCode
	When 'WEEK' Then '52'
	When 'BIWKY' Then '26'
	When 'SEMIMONTH' Then '24'
	When 'MONTH' Then '12'
	When 'QTR' Then '4'
	When 'ANUAL' Then '1'
	End
	,Convert (Varchar,D2.OriginalPolicyEffectiveDate,101)
	,case when  GP.ChangesOnly = 1 then Convert (VarChar, getdate(),101) when ChangeCode_SSNProductLevel = '0' then Convert (VarChar, D2.OriginalPolicyEffectiveDate, 101) else Convert (VarChar, getdate(),101) end
	,Case
		When D.ChangeCode_SSNProductLevel = 'D' Then Convert (VarChar, getdate(),101)
		
	End,
	D.PolicyRelationshipCode,
	D.ProductID
From DataIOCaseCustomizationChange D
Inner Join mapJobVBGroupProduct GP
					On	GP.mapJobID = D.mapJobID
					And	GP.GroupID = D.SourceGroupID
					And GP.ProductID = D.SourceProductID
Inner Join (Select	mapJobID,
	TaxPayerID,
	ProductID,
	Max (OriginalPolicyEffectiveDate) As OriginalPolicyEffectiveDate
	From DataIOCaseCustomizationChange
	Where mapJobID = @intJobID 
	AND mapErrorCode IS NULL
	Group By mapJobID,
	TaxPayerID,
	ProductID) D2
	On	D2.mapJobID = D.mapJobID
	And	D2.TaxPayerID = D.TaxPayerID
	And D2.ProductID = D.ProductID



Where	D.mapJobID = @intJobID 
	And D.mapErrorCode IS NULL

insert into #ResultsPass2
select ClientIdentifier,
	EmployeeSSN,
	EmployeeID,
	BenefitType,
	DeductionType,
	OwnerFirstName,
	OwnerLastName,
	PersonPayPeriodCost,
	null as PayFrequency,
	CoverageEffectiveDate,
	DeductionEffectiveDate,
	DeductionStopDate,
	ProductID
from #Results   
group by ClientIdentifier,
	EmployeeSSN,
	EmployeeID,
	BenefitType,
	DeductionType,
	OwnerFirstName,
	OwnerLastName,
	PersonPayPeriodCost,
	CoverageEffectiveDate,
	DeductionEffectiveDate,
	DeductionStopDate,
	ProductID
 

update #ResultsPass2
set PayFrequency = #Results.PayFrequency
from #Results
where #Results.ClientIdentifier = #ResultsPass2.ClientIdentifier
and #Results.EmployeeID = #ResultsPass2.EmployeeID
and #Results.EmployeeSSN = #ResultsPass2.EmployeeSSN
and #ResultsPass2.PayFrequency is null
and #Results.PolicyRelationshipCode = 'E'
                      

update #ResultsPass2
set PayFrequency = #Results.PayFrequency
from #Results
where #Results.ClientIdentifier = #ResultsPass2.ClientIdentifier
and #Results.EmployeeID = #ResultsPass2.EmployeeID
and #Results.EmployeeSSN = #ResultsPass2.EmployeeSSN
and #ResultsPass2.PayFrequency is null
and #Results.PolicyRelationshipCode = 'S'


update #ResultsPass2
set PayFrequency = #Results.PayFrequency
from #Results
where #Results.ClientIdentifier = #ResultsPass2.ClientIdentifier
and #Results.EmployeeID = #ResultsPass2.EmployeeID
and #Results.EmployeeSSN = #ResultsPass2.EmployeeSSN
and #ResultsPass2.PayFrequency is null
and #Results.PolicyRelationshipCode = 'C'
                      
                       
                      
--INSERT INTO DataIOGenericBenefitCommunications
--(
--	 mapJobID
--	,mapJobRunLogID
--	,mapDirectionFlag
--	,mapSystemID
--	,mapClientID
--	,mapRecordType
--	,KeyField1
--	,KeyField2
--	,KeyField3
--	,Field1
--	,Field2
--	,Field3
--	,Field4
--	,Field5
--	,Field6
--	,Field7
--	,Field8
--	,Field9
--	,Field10
--	,Field11
--	,Field12
--	,Field13
--)

SELECT DISTINCT 
	 @intJobID
	,@intJobRunLogID
	,0
	,@intSystemID
	,@intClientID
	,'D'
	,EmployeeSSN
	,EmployeeSSN
	,ProductID
	,ClientIdentifier
	,EmployeeSSN
	,EmployeeID
	,BenefitType
	,DeductionType
	,OwnerFirstName
	,OwnerLastName
	,PersonPayPeriodCost
	,PayFrequency
	,CoverageEffectiveDate
	,DeductionEffectiveDate
	,DeductionStopDate
	,null
from #ResultsPass2

--SELECT DISTINCT 
--	 @intJobID
--	,@intJobRunLogID
--	,0
--	,@intSystemID
--	,@intClientID
--	,'D'
--	,D.TaxPayerID
--	,D.TaxPayerID
--	,D.ProductID
--	,RIGHT('0000000000' + GP.GroupID, 10)
--	,D.TaxPayerID
--	,case 
--when D.EmployerAssignedEmployeeID is null
--then D.TaxPayerID
--when len(D.EmployerAssignedEmployeeID) = 0
--then D.TaxPayerID
--else D.EmployerAssignedEmployeeID
--end
--	,GP.ProductConversionValue
--	,case when ChangeCode_SSNProductLevel = '0'  then '' else ChangeCode_SSNProductLevel end
--	,D.OwnerFirstName
--	,D.OwnerLastName
--	,Case
--		When D.ChangeCode_SSNProductLevel = 'D' Then '0.00' 
--		Else D.BillPremiumAmount_SSNProductLevel 
--	End
--	,Case D.BillFrequencyCode
--	When 'WEEK' Then '52'
--	When 'BIWKY' Then '26'
--	When 'SEMIMONTH' Then '24'
--	When 'MONTH' Then '12'
--	When 'QTR' Then '4'
--	When 'ANUAL' Then '1'
--	End
--	,Convert (Varchar,D2.OriginalPolicyEffectiveDate,101)
--	,case when  GP.ChangesOnly = 1 then Convert (VarChar, getdate(),101) when ChangeCode_SSNProductLevel = '0' then Convert (VarChar, D2.OriginalPolicyEffectiveDate, 101) else Convert (VarChar, getdate(),101) end
--	,Case
--		When D.ChangeCode_SSNProductLevel = 'D' Then Convert (VarChar, getdate(),101)
		
--	End
--	,NULL
--From DataIOCaseCustomizationChange D
--Inner Join mapJobVBGroupProduct GP
--					On	GP.mapJobID = D.mapJobID
--					And	GP.GroupID = D.SourceGroupID
--					And GP.ProductID = D.SourceProductID
--Inner Join (Select	mapJobID,
--	TaxPayerID,
--	ProductID,
--	Max (OriginalPolicyEffectiveDate) As OriginalPolicyEffectiveDate
--	From DataIOCaseCustomizationChange
--	Where mapJobID = @intJobID 
--	AND mapErrorCode IS NULL
--	Group By mapJobID,
--	TaxPayerID,
--	ProductID) D2
--	On	D2.mapJobID = D.mapJobID
--	And	D2.TaxPayerID = D.TaxPayerID
--	And D2.ProductID = D.ProductID



--Where	D.mapJobID = @intJobID 
--	And D.mapErrorCode IS NULL
                      
                      
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                       
                      
                        
END TRY                      
                        
                      
                      
BEGIN CATCH                       
                      
   --Get the SP Name from the SysObjects Table                      
   SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID                      
                      
   -- Store the Error Message in the var                      
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                      
                         
   --This will Raise the Error with the SP Name :: Error Message Set Above                      
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                      
                         
   /*************************************************************************                      
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                      
   *************************************************************************/                      
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                      
                         
                         
   RAISERROR(@varMessage, 16, 1)                      
                      
END CATCH                      

GO

EXEC DBA.StageToDBO

GO