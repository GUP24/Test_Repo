--EXEC DBA.StageToDBO    
    
CREATE PROCEDURE [STAGE].[sp_JobLogic_bSwift_SDCC_VB_Import]       
(      
 		        @intClientID  as int,   
		        @intJobID    as int, 
		        @intSystemID as int, 
		        @intJobRunLogID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int    
)      
      
AS      
      
/******************************************************************      
Purpose : This Proc maps SDCC VB Coverage data to the BSwift Benefits 
		  Import Spec        
      
Inputs  :   
        
Returns :         
      
Authors : Jeremy Gannaway		11/02/2010   
      
History:       
          
Notes:        

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_bSwift_SDCC_VB_Import]	@intEmployersID, 
													@intJobsID,
													@intLogLoadID,
													@intTestMode,
													@intAuditMode,
													@intTrackChanges  
*******************************************************************/      
DECLARE @intError    int      
DECLARE @varMessage    varchar(255)      
DECLARE @varSPName    varchar(50)      
    
DECLARE @vcDefaultNHClassDateToHireDate varchar(255)      
      
DECLARE @dteMaxDate    smalldatetime      
      
DECLARE @varStoredProc   varchar(200)      
DECLARE @varLogMsg    varchar(200)      
   
      
SET NOCOUNT ON      
      
SET @varStoredProc = 'sp_JobLogic_bSwift_SDCC_VB_Import'      

EXEC sp_br_DataIO_DynamicMapping @intClientID, 
								 @intJobID,
								 @intSystemID,
								 @intJobRunLogID,
								 @intProcessGroupID
								

--/*************************************************************************
-- Move Data to DataOutGeneric
--*************************************************************************/    
--SET @varLogMsg = 'Move Data to DataOutGeneric'
--
--INSERT INTO DataOutGeneric
--(
--	 mapDataChangeDate
--	,mapJobID
--	,mapJobRunLogID
--	,mapDirectionFlag
--	,mapSystemID
--	,mapClientID
--	,mapRecordType
--	,mapActionCode
--	,mapErrorCode
--	,Field1											--UserID
--	,Field2											--GroupNumber
--	,Field3											--LastName
--	,Field4											--FirstName
--	,Field5											--MiddleInitial
--	,Field6											--SSN
--	,Field7											--BenefitPlanImportCode
--	,Field8											--EffectiveDate
--	,Field9											--TerminationDate
--	,Field10										--CostTierEffectiveDate
--	,Field11										--EmployeeCost
--	,Field12										--EmployerCost
--	,Field13										--CoverageTier
--	,Field14										--CoverageAmount1
--	,Field15										--CoverageAmount2
--	,Field16										--ChoiceText1
--	,Field17										--ChoiceText2
--	,Field18										--ChoiceText3
--	,Field19										--ChoiceText4
--	,Field20										--ChoiceText5
--	,Field21										--ChoiceText6
--	,Field22										--ChoiceText7
--	,Field23										--ChoiceText8
--	,Field24										--PerPayPeriodAmount1
--	,Field25										--PerPayPeriodAmount2
--	,Field26										--PreTaxPostTax
--	,Field27										--EnrollmentStatus
--)
--SELECT DISTINCT mapDataChangeDate				
--	,mapJobID									
--	,mapJobRunLogID								
--	,mapDirectionFlag							
--	,mapSystemID								
--	,mapClientID								
--	,mapRecordType								
--	,mapActionCode								
--	,mapErrorCode								
--	,MemberID										--UserID
--	,ClientGroupID									--GroupNumber
--	,NULL											--LastName
--	,NULL											--FirstName
--	,NULL											--MiddleInitial
--	,MemberID										--SSN
--	,BenefitID										--BenefitPlanImportCode
--	,CONVERT(varchar,CoverageBeginDate, 101)		--EffectiveDate
--	,CONVERT(varchar,TerminationAssignmentDate,101)	--TerminationDate
--	,NULL											--CostTierEffectiveDate
--	,SubscriberCost									--EmployeeCost
--	,'1.00'											--EmployerCost
--	,NULL											--CoverageTier
--	,NULL											--CoverageAmount1
--	,NULL											--CoverageAmount2
--	,NULL											--ChoiceText1
--	,NULL											--ChoiceText2
--	,NULL											--ChoiceText3
--	,NULL											--ChoiceText4
--	,NULL											--ChoiceText5
--	,NULL											--ChoiceText6
--	,NULL											--ChoiceText7
--	,NULL											--ChoiceText8
--	,SubscriberCost									--PerPayPeriodAmount1
--	,'0.00'											--PerPayPeriodAmount2
--	,'0'											--PreTaxPostTax
--	,'A'											--EnrollmentStatus	
--FROM DataIOMemberCoverage COV
--WHERE COV.mapJobID = @intJobID
--	AND COV.mapClientID = @intClientID
--	AND COV.mapDirectionFlag = 0
--
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
    
RETURN      
      
      
ERRORHANDLER:      
 --Get the SP Name from the SysObjects Table      
 SELECT @varSPName = Name      
 FROM SysObjects      
 WHERE ID = @@PROCID      
      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 1 THEN 'Error at ' + @varLogMsg      
   ELSE 'General Error at #' + Cast(@intError as varchar)      
  END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
       
 /*************************************************************************      
  Log Error and Conclude Job Logging to mapDataProcessorMonitor      
 *************************************************************************/      
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0         
       
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 