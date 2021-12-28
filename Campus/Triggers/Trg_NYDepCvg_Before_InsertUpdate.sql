if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NYDepCov_Before_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NYDepCov_Before_InsertUpdate]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NYDepCov_Before_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NYDepCov_Before_Insert]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_NYDepCov_Before_Insert ON dbo.NextYearDependentCoverage 
INSTEAD OF INSERT
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		Checking TerminationAssignmentDate
CAMPUS VERSION: 6.6
DATE CREATED:	4/25/2005
AUTHOR: 	yogesh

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

		BEGIN
			Insert into NextYearDependentCoverage 
			(DependentCoveragesID,DependentsID,PersonsCoverageID,EmployersID,ProductStartDate,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,
			TerminationAssignmentDate,PseudoSSN,eeElectionTypeiD,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,
			AssignmentDate,OverageCoverageFlag,PriorCoverageMonth,ReasonID,ReasonText,Employerkey,DataChangeDate,AuditlogonID,
			ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate)
			Select DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, CoverageChangeDate,
			Case	When (CoverageEndDate is NOT NULL and CoverageEndDate < CoverageChangeDate) then CoverageChangeDate 
					Else CoverageEndDate 
					End,
			Case	When (CoverageEndDate is NOT NULL AND TerminationAssignmentDate is NULL) then getdate()
					When (CoverageEndDate is NULL  and TerminationAssignmentDate is NOT NULL) THEN @nullstr 
					Else TerminationAssignmentDate 
					End,
			PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, 
			OverageCoverageFlag, PriorCoverageMonth, ReasonID, ReasonText, EmployerKey, DataChangeDate, AuditLogonID,
			ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate 
			From inserted

		END
	END
ELSE
	-- Trigger Bypass
	BEGIN
		Insert into NextYearDependentCoverage 
			(DependentCoveragesID,DependentsID,PersonsCoverageID,EmployersID,ProductStartDate,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,
			TerminationAssignmentDate,PseudoSSN,eeElectionTypeiD,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,
			AssignmentDate,OverageCoverageFlag,PriorCoverageMonth,ReasonID,ReasonText,Employerkey,DataChangeDate,AuditlogonID,
			ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate)
		Select DependentCoveragesID,DependentsID,PersonsCoverageID,EmployersID,ProductStartDate,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,
			TerminationAssignmentDate,PseudoSSN,eeElectionTypeiD,eeEventID,EventDate,PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,
			AssignmentDate,OverageCoverageFlag,PriorCoverageMonth,ReasonID,ReasonText,Employerkey,DataChangeDate,AuditlogonID,
			ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate
		From Inserted
	END

GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NYDepCov_Before_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NYDepCov_Before_Update]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_NYDepCov_Before_Update ON dbo.NextYearDependentCoverage 
INSTEAD OF UPDATE 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		Checking TerminationAssignmentDate
CAMPUS VERSION: 6.6
DATE CREATED:	7/25/2005
AUTHOR: 	yogesh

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

		BEGIN
			Update 	dc
			set	DependentCoveragesID = I.DependentCoveragesID,
				DependentsID = I.DependentsID,
				PersonsCoverageID = I.PersonsCoverageID, 
				EmployersID = I.EmployersID,
				ProductStartDate = I.ProductStartDate,
				CoverageBeginDate = I.CoverageBeginDate, 
				CoverageChangeDate = I.CoverageChangeDate,
				CoverageEndDate =	Case	When (I.CoverageEndDate is NOT NULL and I.CoverageEndDate < I.CoverageChangeDate) then I.CoverageChangeDate 
											Else I.CoverageEndDate 
											End,
				TerminationAssignmentDate = Case	When (I.CoverageEndDate is NOT NULL and dc.TerminationAssignmentDate is null and I.TerminationAssignmentDate is null) then getdate()
										    			When (I.CoverageEndDate is NULL and dc.TerminationAssignmentDate is NOT NULL) then @nullstr 
										    			Else I.TerminationAssignmentDate 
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
			From NextYearDependentCoverage DC INNER JOIN inserted I ON
			DC.DependentCoveragesID = I.DependentCoveragesID
		END
	END
ELSE
	-- Trigger Bypass
	BEGIN
		Update nydc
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
		From NextYearDependentCoverage nydc 
		Inner Join Inserted I
			ON	nydc.DependentCoveragesID = I.DependentCoveragesID
	END

GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO
