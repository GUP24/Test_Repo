if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_AppPersonsHSAContribution_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_AppPersonsHSAContribution_InsertUpdate]
GO

SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_AppPersonsHSAContribution_InsertUpdate ON dbo.AppPersonsHSAContribution
FOR INSERT, UPDATE 

AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:			AppPersonsHSAContribution Insert & Update
CAMPUS VERSION: 9.05
DATE CREATED:	3/11/2009
AUTHOR: 		Carlis Knight

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)

BEGIN

	-- Take care of existing records
	UPDATE	phc
	SET		phc.EmployerContribution = i.EmployerContribution,
			phc.PersonContribution = i.PersonContribution,
			phc.MaxContributionMonth1 = i.MaxContributionMonth1,
			phc.MaxContributionMonth2 = i.MaxContributionMonth2,
			phc.MaxContributionMonth3 = i.MaxContributionMonth3,
			phc.MaxContributionMonth4 = i.MaxContributionMonth4,
			phc.MaxContributionMonth5 = i.MaxContributionMonth5,
			phc.MaxContributionMonth6 = i.MaxContributionMonth6,
			phc.MaxContributionMonth7 = i.MaxContributionMonth7,
			phc.MaxContributionMonth8 = i.MaxContributionMonth8,
			phc.MaxContributionMonth9 = i.MaxContributionMonth9,
			phc.MaxContributionMonth10 = i.MaxContributionMonth10,
			phc.MaxContributionMonth11 = i.MaxContributionMonth11,
			phc.MaxContributionMonth12 = i.MaxContributionMonth12,
			phc.DataChangeDate = i.DataChangeDate,
			phc.AuditLogonID = i.AuditLogonID
	FROM	AppPersonsHSAContribution app
			INNER JOIN inserted i 
				ON app.PersonsID = i.PersonsID AND app.ProductsID = i.ProductsID AND app.CalendarYear = i.CalendarYear AND app.AppPersonRecordID = i.AppPersonRecordID
			INNER JOIN PersonsHSAContribution phc 
				ON app.PersonsID = phc.PersonsID AND app.ProductsID = phc.ProductsID AND app.CalendarYear = phc.CalendarYear
			LEFT OUTER JOIN AppPersonCoverage apc
				ON app.PersonsID = apc.PersonsID AND app.AppPersonRecordID = apc.AppPersonRecordID
	WHERE	apc.PersonsCoverageID IS NULL 
			OR (apc.eeApprovalFlagID = 1 AND apc.CoverageChangeDate <= getdate() 
				AND (apc.CoverageEndDate > getdate() OR apc.CoverageEndDate IS NULL))

	DELETE	app
	FROM	AppPersonsHSAContribution app
			INNER JOIN inserted i 
				ON app.PersonsID = i.PersonsID AND app.ProductsID = i.ProductsID AND app.CalendarYear = i.CalendarYear AND app.AppPersonRecordID = i.AppPersonRecordID
			INNER JOIN PersonsHSAContribution phc 
				ON app.PersonsID = phc.PersonsID AND app.ProductsID = phc.ProductsID AND app.CalendarYear = phc.CalendarYear
			LEFT OUTER JOIN AppPersonCoverage apc
				ON app.PersonsID = apc.PersonsID AND app.AppPersonRecordID = apc.AppPersonRecordID
	WHERE	apc.PersonsCoverageID IS NULL 
			OR (apc.eeApprovalFlagID = 1 AND apc.CoverageChangeDate <= getdate() 
				AND (apc.CoverageEndDate > getdate() OR apc.CoverageEndDate IS NULL))

	--Take care of new records
	INSERT INTO PersonsHSAContribution (	PersonsID,ProductsID,CalendarYear,EmployersID,EmployerContribution,PersonContribution,MaxContributionMonth1,
										MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,
										MaxContributionMonth6,MaxContributionMonth7,MaxContributionMonth8,MaxContributionMonth9,
										MaxContributionMonth10,MaxContributionMonth11,MaxContributionMonth12,DataChangeDate,AuditLogonID)
	SELECT	i.PersonsID,i.ProductsID,i.CalendarYear,i.EmployersID,i.EmployerContribution,i.PersonContribution,i.MaxContributionMonth1,
			i.MaxContributionMonth2,i.MaxContributionMonth3,i.MaxContributionMonth4,i.MaxContributionMonth5,i.MaxContributionMonth6,
			i.MaxContributionMonth7,i.MaxContributionMonth8,i.MaxContributionMonth9,i.MaxContributionMonth10,i.MaxContributionMonth11,
			i.MaxContributionMonth12,i.DataChangeDate,i.AuditLogonID
	FROM	AppPersonsHSAContribution app
			INNER JOIN inserted i 
				ON app.PersonsID = i.PersonsID AND app.ProductsID = i.ProductsID AND app.CalendarYear = i.CalendarYear AND app.AppPersonRecordID = i.AppPersonRecordID
			LEFT OUTER JOIN PersonsHSAContribution phc 
				ON app.PersonsID = phc.PersonsID AND app.ProductsID = phc.ProductsID AND app.CalendarYear = phc.CalendarYear
			LEFT OUTER JOIN AppPersonCoverage apc
				ON app.PersonsID = apc.PersonsID AND app.AppPersonRecordID = apc.AppPersonRecordID
	WHERE	phc.PersonsID IS NULL AND (apc.PersonsCoverageID IS NULL 
			OR (apc.eeApprovalFlagID = 1 AND apc.CoverageChangeDate <= getdate() 
				AND (apc.CoverageEndDate > getdate() OR apc.CoverageEndDate IS NULL)))

	DELETE	app
	FROM	AppPersonsHSAContribution app
			INNER JOIN inserted i 
				ON app.PersonsID = i.PersonsID AND app.ProductsID = i.ProductsID AND app.CalendarYear = i.CalendarYear AND app.AppPersonRecordID = i.AppPersonRecordID
			LEFT OUTER JOIN PersonsHSAContribution phc 
				ON app.PersonsID = phc.PersonsID AND app.ProductsID = phc.ProductsID AND app.CalendarYear = phc.CalendarYear
			LEFT OUTER JOIN AppPersonCoverage apc
				ON app.PersonsID = apc.PersonsID AND app.AppPersonRecordID = apc.AppPersonRecordID
	WHERE	phc.PersonsID IS NULL AND (apc.PersonsCoverageID IS NULL 
			OR (apc.eeApprovalFlagID = 1 AND apc.CoverageChangeDate <= getdate() 
				AND (apc.CoverageEndDate > getdate() OR apc.CoverageEndDate IS NULL)))

END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
