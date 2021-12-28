/******************************************************************************************
PROCEDURE NAME:	stp_S_NextYearPersonCoverage
AUTHOR:		Carlis Knight
DATE CREATED:	3/9/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_NextYearPersonCoverage
	@PersonsID int,
	@ProductsID int

AS

SET NOCOUNT ON

CREATE TABLE #Temp(
	Credits decimal(18,4),GoalAmount decimal(18,2),MonthlyCostPost decimal(18,2),MonthlyCostPre decimal(18,2),MonthlyPremium decimal(18,2), 
	OriginalVolume decimal(18,4),PayPeriodCostPost decimal(18,2),PayPeriodCostPre decimal(18,2),Rate decimal(18,4),RatePer decimal(18,2), Volume decimal(18,2),
	AppPersonRecordID int,AuditLogonID int, eeApprovalFlagID int , eeCoverageLevelsID int , eeElectionTypeID int , eeEventID int , EmployersID int , 
	ExcessCreditRecordID int , FlexCreditRecordID int , OptionsID int , PendingPersRecordID int , PersonsCoverageID int , PersonsID int , PriorCoverageMonth int , 
	ProductsID int , ReasonID int , SaveOrder int , VolumeAge int , ApprovalDate smalldatetime , AssignmentDate smalldatetime , CarrierStartDate smalldatetime , 
	CarrierTerminationDate smalldatetime , CoverageBeginDate smalldatetime , CoverageChangeDate smalldatetime , CoverageCostChangeDate smalldatetime , 
	CoverageEndDate smalldatetime , DataChangeDate smalldatetime , EventDate smalldatetime , PaidThroughDate smalldatetime , ProdOptCovTerminationDate smalldatetime , 
	ProductStartDate smalldatetime , ProofRequiredDate smalldatetime , ProofSubmissionDate smalldatetime , TerminationAssignmentDate smalldatetime , 
	EstPCP1Patient tinyint , EstPCP2Patient tinyint , FastAppStatusFlag tinyint , PendingFlag tinyint , ProcessFlag tinyint , TaxFlag tinyint , 
	ApprovedBy varchar (50) , BillingCode varchar (50) , ChangeComment varchar (250) , EmployerKey varchar (30) , PCPName1 varchar (100) , PCPName2 varchar (100) , 
	ProofDocument varchar (100) , PseudoSSN varchar (15) , ReasonText varchar (256) , RejectionReason varchar (255), ConfirmationFlag tinyint,
	ConfirmationDateTime smalldatetime,TableFlag tinyint)

INSERT INTO #Temp (
		PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,
		TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,
		eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,
		GoalAmount,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Volume,EmployerKey,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,
		ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,AuditLogonID,Credits,OriginalVolume,VolumeAge,TableFlag)
SELECT	PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,
		TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,
		eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,
		GoalAmount,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Volume,EmployerKey,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,
		ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,AuditLogonID,Credits,OriginalVolume,VolumeAge,1
FROM	NextYearPersonCoverage
WHERE	PersonsID = @PersonsID
		AND ProductsID = @ProductsID

INSERT INTO #Temp (
		PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,
		TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,
		eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,
		GoalAmount,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,
		ProofDocument,ProofSubmissionDate,ProofRequiredDate,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,ConfirmationDateTime,ReasonID,
		ReasonText,PriorCoverageMonth,DataChangeDate,AuditLogonID,OriginalVolume,VolumeAge,FastAppStatusFlag,TableFlag)
SELECT	Top 1 PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,
		TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,
		eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,
		GoalAmount,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,
		ProofDocument,ProofSubmissionDate,ProofRequiredDate,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,ConfirmationDateTime,ReasonID,
		ReasonText,PriorCoverageMonth,DataChangeDate,AuditLogonID,OriginalVolume,VolumeAge,FastAppStatusFlag,2
FROM	NextYearPendingPersCoverage
WHERE	PersonsID = @PersonsID
		AND ProductsID = @ProductsID
ORDER BY AssignmentDate DESC

SELECT TOP 1 * FROM #Temp ORDER BY AssignmentDate DESC, TableFlag DESC
DROP TABLE #Temp