if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_AppDepCov_Before_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [trg_AppDepCov_Before_InsertUpdate]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_AppDepCov_Before_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [trg_AppDepCov_Before_Insert]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_AppDepCov_Before_Insert ON dbo.AppDependentCoverage 
INSTEAD OF INSERT
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		AppDependentCoverage Record Before Insert
CAMPUS VERSION: 6.6
DATE CREATED:	[04/21/2005]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________________________
6/14/2007	Subhash		Multiple future effective coverages TD#6609
2/27/2008	BViall		Added Trigger Bypass Code (TD #8439)
2/28/2008	Subhash		TD 7489 Same cov begin & end dated records need to be retained for audit
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @nullstr varchar(10)

		Set @nullstr = null

		Insert 	into 	AppDependentCoverage  
			(AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
			CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1,
			PCPName2,EstPCP1Patient, EstPCP2Patient,AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
			RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText,AppPersonRecordID,
			DataChangeDate, AuditLogonID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,ProductsID,OptionsID,eeCoverageLevelsID)
		Select 	AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
			CoverageChangeDate,  
			Case 	When (CoverageEndDate is NOT NULL and CoverageEndDate < CoverageChangeDate) then CoverageChangeDate 
					Else CoverageEndDate End,
			Case 	When (CoverageEndDate is NOT NULL AND TerminationAssignmentDate is NULL) then getdate() 
					Else 
						Case 	When (CoverageEndDate is NULL  and TerminationAssignmentDate is NOT NULL) THEN @nullstr 
								Else TerminationAssignmentDate End 
					End,
			PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, 
			EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
			RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, 
			AppPersonRecordID, DataChangeDate, AuditLogonID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,ProductsID,
			OptionsID,eeCoverageLevelsID
		From inserted 
		/*
		Where datediff(day,CoverageBeginDate,(Case When CoverageEndDate is NOT NULL and CoverageEndDate < CoverageChangeDate Then CoverageChangeDate --if covenddate is equal to covbegindate no need to insert
							When CoverageEndDate is NOT NULL then CoverageEndDate
							Else dateadd(day,1,CoverageBeginDate) --if no coverage enddate, then make it insert
							End)) <> 0
		*/					
	END
ELSE		
	-- Trigger Bypass
	BEGIN
		Insert 	into 	AppDependentCoverage  
			(AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
			CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1,
			PCPName2,EstPCP1Patient, EstPCP2Patient,AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
			RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText,AppPersonRecordID,
			DataChangeDate, AuditLogonID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,ProductsID,OptionsID,eeCoverageLevelsID)
		Select AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
			CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1,
			PCPName2,EstPCP1Patient, EstPCP2Patient,AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
			RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText,AppPersonRecordID,
			DataChangeDate, AuditLogonID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,ProductsID,OptionsID,eeCoverageLevelsID
		From Inserted
	END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_AppDepCov_Before_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_AppDepCov_Before_Update]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO


CREATE TRIGGER Trg_AppDepCov_Before_Update ON dbo.AppDependentCoverage 
INSTEAD OF UPDATE
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		AppDependentCoverage Record Before Update
CAMPUS VERSION: 6.6
DATE CREATED:	[04/21/2005]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
2/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
___________________________________________________________________________________________________________________
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @nullstr varchar(10)

		Set @nullstr = null

		Update 	ADC
		set	AppDepRecordID = I.AppDepRecordID, 
			DependentCoveragesID = I.DependentCoveragesID, 
			DependentsID = I.DependentsID, 
			PersonsCoverageID = I.PersonsCoverageID, 
			EmployersID = I.EmployersID,
			ProductStartDate = I.ProductStartDate, 
			CoverageBeginDate = I.CoverageBeginDate, 
			CoverageChangeDate = I.CoverageChangeDate,
			CoverageEndDate = Case 	When (I.CoverageEndDate is NOT NULL and I.CoverageEndDate < I.CoverageChangeDate) then I.CoverageChangeDate 
										Else I.CoverageEndDate End,
			TerminationAssignmentDate =	Case When (I.CoverageEndDate is NOT NULL) THEN 
													Case 	When (ADC.TerminationAssignmentDate is null and I.TerminationAssignmentDate is null) then getdate() 
															Else I.TerminationAssignmentDate End
											Else 
												Case When (ADC.TerminationAssignmentDate is NOT NULL) then @nullstr 
												Else I.TerminationAssignmentDate End 
											End,
			PseudoSSN = I.PseudoSSN, 
			eeElectionTypeID = I.eeElectionTypeID, 
			eeEventID = I.eeEventID, 
			EventDate = I.EventDate, 
			PCPName1 = I.PCPName1, 
			PCPName2 = I.PCPName2, 
			EstPCP1Patient = I.EstPCP1Patient, 
			EstPCP2Patient = I.EstPCP2Patient, 
			AssignmentDate = Case	When (I.CoverageEndDate is NOT NULL) THEN 
										Case 	When (ADC.TerminationAssignmentDate is null and I.TerminationAssignmentDate is null) then ADC.AssignmentDate 
												Else I.AssignmentDate End
									Else 
										Case When (ADC.TerminationAssignmentDate is NOT NULL) then getdate() 
										Else I.AssignmentDate End 
									End,
			OverageCoverageFlag = I.OverageCoverageFlag, 
			EmployerKey = I.EmployerKey, 
			eeApprovalFlagID = I.eeApprovalFlagID, 
			ApprovedBy = I.ApprovedBy, 
			ApprovalDate = I.ApprovalDate, 
			RejectionReason = I.RejectionReason, 
			ProofDocument = I.ProofDocument, 
			ProofSubmissionDate = I.ProofSubmissionDate, 
			SaveOrder = I.SaveOrder, 
			PriorCoverageMonth = I.PriorCoverageMonth, 
			ReasonID = I.ReasonID, 
			ReasonText = I.ReasonText, 
			AppPersonRecordID = I.AppPersonRecordID, 
			DataChangeDate = I.DataChangeDate, 
			AuditLogonID = I.AuditLogonID,
			CarrierStartDate = I.CarrierStartDate,
			CarrierTerminationDate = I.CarrierTerminationDate,
			ProdOptCovTerminationDate = I.ProdOptCovTerminationDate,
			ProductsID = I.ProductsID,
			OptionsID = I.OptionsID,
			eeCoverageLevelsID = I.eeCoverageLevelsID
		From 	AppDependentCoverage ADC, inserted I 
		Where 	ADC.AppDepRecordID = I.AppDepRecordID 

	END
ELSE		
	-- Trigger Bypass
	BEGIN
		Update 	adc
		set	AppDepRecordID				= I.AppDepRecordID, 
			DependentCoveragesID		= I.DependentCoveragesID, 
			DependentsID				= I.DependentsID, 
			PersonsCoverageID			= I.PersonsCoverageID, 
			EmployersID					= I.EmployersID,
			ProductStartDate			= I.ProductStartDate, 
			CoverageBeginDate			= I.CoverageBeginDate, 
			CoverageChangeDate			= I.CoverageChangeDate,
			CoverageEndDate				= I.CoverageEndDate,
			TerminationAssignmentDate	= I.TerminationAssignmentDate,
			PseudoSSN					= I.PseudoSSN, 
			eeElectionTypeID			= I.eeElectionTypeID, 
			eeEventID					= I.eeEventID, 
			EventDate					= I.EventDate, 
			PCPName1					= I.PCPName1, 
			PCPName2					= I.PCPName2, 
			EstPCP1Patient				= I.EstPCP1Patient, 
			EstPCP2Patient				= I.EstPCP2Patient, 
			AssignmentDate				= I.AssignmentDate,
			OverageCoverageFlag			= I.OverageCoverageFlag, 
			EmployerKey					= I.EmployerKey, 
			eeApprovalFlagID			= I.eeApprovalFlagID, 
			ApprovedBy					= I.ApprovedBy, 
			ApprovalDate				= I.ApprovalDate, 
			RejectionReason				= I.RejectionReason, 
			ProofDocument				= I.ProofDocument, 
			ProofSubmissionDate			= I.ProofSubmissionDate, 
			SaveOrder					= I.SaveOrder, 
			PriorCoverageMonth			= I.PriorCoverageMonth, 
			ReasonID					= I.ReasonID, 
			ReasonText					= I.ReasonText, 
			AppPersonRecordID			= I.AppPersonRecordID, 
			DataChangeDate				= I.DataChangeDate, 
			AuditLogonID				= I.AuditLogonID,
			CarrierStartDate			= I.CarrierStartDate,
			CarrierTerminationDate		= I.CarrierTerminationDate,
			ProdOptCovTerminationDate	= I.ProdOptCovTerminationDate,
			ProductsID					= I.ProductsID,
			OptionsID					= I.OptionsID,
			eeCoverageLevelsID			= I.eeCoverageLevelsID
		From 	AppDependentCoverage adc
		Inner Join Inserted I 
			On	adc.AppDepRecordID = I.AppDepRecordID 
	END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


