if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_DepCov_Before_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_DepCov_Before_InsertUpdate]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_DepCov_Before_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_DepCov_Before_Insert]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_DepCov_Before_Insert ON dbo.DependentCoverage 
INSTEAD OF INSERT 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		Checking Coverage End Date
CAMPUS VERSION: 6.6
DATE CREATED:	[04/22/2005]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
___________________________________________________________________________________________________________________
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @nullstr varchar(10)

		Set @nullstr = null

			Insert into DependentCoverage 
				(DependentCoveragesID,DependentsID,PersonsCoverageID,EmployersID,ProductStartDate,CoverageBeginDate,CoverageChangeDate,
				CoverageEndDate,TerminationAssignmentDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,
				AssignmentDate,OverageCoverageFlag,PriorCoverageMonth,ReasonID,ReasonText,EmployerKey,DataChangeDate,AuditLogonID,ProductsID,OptionsID,
				eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate)
			Select DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, CoverageChangeDate, 
					Case	When (CoverageEndDate is NOT NULL and CoverageEndDate < CoverageChangeDate) then CoverageChangeDate 
							Else CoverageEndDate End,
					Case When (CoverageEndDate is NOT NULL AND TerminationAssignmentDate is NULL) then getdate() 
							Else 
								Case 	When (CoverageEndDate is NULL  and TerminationAssignmentDate is NOT NULL) THEN @nullstr 
										Else TerminationAssignmentDate End 
							End,
				PseudoSSN,eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, 
				OverageCoverageFlag, PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, DataChangeDate, AuditLogonID,ProductsID,OptionsID,
				eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate 
			From inserted 
			
	END
ELSE
	-- Trigger Bypass
	BEGIN
		Insert into DependentCoverage 
			(DependentCoveragesID,DependentsID,PersonsCoverageID,EmployersID,ProductStartDate,CoverageBeginDate,CoverageChangeDate,
			CoverageEndDate,TerminationAssignmentDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,
			AssignmentDate,OverageCoverageFlag,PriorCoverageMonth,ReasonID,ReasonText,EmployerKey,DataChangeDate,AuditLogonID,ProductsID,OptionsID,
			eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate)
		Select DependentCoveragesID,DependentsID,PersonsCoverageID,EmployersID,ProductStartDate,CoverageBeginDate,CoverageChangeDate,
			CoverageEndDate,TerminationAssignmentDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,
			AssignmentDate,OverageCoverageFlag,PriorCoverageMonth,ReasonID,ReasonText,EmployerKey,DataChangeDate,AuditLogonID,ProductsID,OptionsID,
			eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate
		From Inserted
	END
GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_DepCov_Before_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_DepCov_Before_Update]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_DepCov_Before_Update ON dbo.DependentCoverage 
INSTEAD OF UPDATE 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		Checking Coverage End Date
CAMPUS VERSION: 6.6
DATE CREATED:	[04/22/2005]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
___________________________________________________________________________________________________________________
--------------------------------------------------------------------------------------------------------------------------------------------*/

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @nullstr varchar(10)

		Set @nullstr = null

		Update 	DC
			set	DependentCoveragesID = I.DependentCoveragesID,
				DependentsID = I.DependentsID,
				PersonsCoverageID = I.PersonsCoverageID, 
				EmployersID = I.EmployersID,
				ProductStartDate = I.ProductStartDate,
				CoverageBeginDate = I.CoverageBeginDate, 
				CoverageChangeDate = I.CoverageChangeDate,
				CoverageEndDate = Case 	When (I.CoverageEndDate is NOT NULL and I.CoverageEndDate < I.CoverageChangeDate) then I.CoverageChangeDate 
											Else I.CoverageEndDate End,
				TerminationAssignmentDate = Case 	When (I.CoverageEndDate is NOT NULL) THEN 
														Case 	When (dc.TerminationAssignmentDate is null and I.TerminationAssignmentDate is null) then getdate() 
																Else I.TerminationAssignmentDate End
													Else 
														Case 	When (dc.TerminationAssignmentDate is NOT NULL) then @nullstr 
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
				AssignmentDate = I.AssignmentDate,
				OverageCoverageFlag = I.OverageCoverageFlag, 
				PriorCoverageMonth = I.PriorCoverageMonth,
				ReasonID = I.ReasonID,
				ReasonText = I.ReasonText,
				EmployerKey = I.EmployerKey, 
				DataChangeDate = I.DataChangeDate,
				AuditLogonID = I.AuditLogonID,
				ProductsID = I.ProductsID,
				OptionsID = I.OptionsID,
				eeCoverageLevelsID = I.eeCoverageLevelsID,
				CarrierStartDate = I.CarrierStartDate,
				CarrierTerminationDate = I.CarrierTerminationDate,
				ProdOptCovTerminationDate = I.ProdOptCovTerminationDate
		From	DependentCoverage DC 
				INNER JOIN  inserted I ON DC.DependentCoveragesID = I.DependentCoveragesID 

	END
ELSE
	-- Trigger Bypass
	BEGIN
		Update 	dc
			set	DependentCoveragesID		= I.DependentCoveragesID,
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
				PriorCoverageMonth			= I.PriorCoverageMonth,
				ReasonID					= I.ReasonID,
				ReasonText					= I.ReasonText,
				EmployerKey					= I.EmployerKey, 
				DataChangeDate				= I.DataChangeDate,
				AuditLogonID				= I.AuditLogonID,
				ProductsID					= I.ProductsID,
				OptionsID					= I.OptionsID,
				eeCoverageLevelsID			= I.eeCoverageLevelsID,
				CarrierStartDate			= I.CarrierStartDate,
				CarrierTerminationDate		= I.CarrierTerminationDate,
				ProdOptCovTerminationDate	= I.ProdOptCovTerminationDate
		From	DependentCoverage dc 
		Inner Join	Inserted I 
			On dc.DependentCoveragesID = I.DependentCoveragesID 
	END

GO