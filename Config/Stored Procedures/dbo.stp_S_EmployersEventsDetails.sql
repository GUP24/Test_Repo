SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

/****** Object:  Stored Procedure dbo.stp_S_EmployersEventsDetails    Script Date: 05/01/2002 3:08:18 PM ******/
Create Procedure stage.stp_S_EmployersEventsDetails
	@EmployersID int,
	@eeEventsID int,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/21/2002
	Created By			: Yogesh P
	Description			: This procedure returns the details of a specific Events configuration.

	Modification Date	: 6/267/2002
	Modified By			: Yogesh P
	Description			:This procedure is modified for Ver 4.0. The BenDepFlag is configurable and has to be returned to the object

	Modification Date	: 5/10/2005
	Modified By			: Steven
	Description			: 6.6 eeIRSEventID field

	Modification Date	: 1/29/2008
	Modified By			: Subhash
	Description			: JSL Enhancements: Future Event Dates

	Modification Date	: 1/19/2010
	Modified By			: Subhash
	Description			: CVS/KC's enhancements: Extend grace period
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	Set @cmd = 'Select ee.eeEventsID,eee.EventName,eee.NavigationBarLabel as SysNavigationBarLabel,
			ee.EmployersID,ee.EmployersEventName,ee.NavigationBarLabel,ee.CertificationName,ee.BenDepFlag,
			ee.GracePeriod,ee.GraceGoneMessage,ee.ProofRequired,ee.COBRAFlag,ee.AuditLogonID,ee.DataChangeDate,ee.EmployerKey,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
					where CNFLogonID = ee.AuditlogonID)) as LastLogonName, ee.eeIRSEventID, ee.NumberOfDaysInFuture,
			(Case When (e.FutureEventsFlag > 0 and eee.SupportFutureDatesFlag = 1) then 1 else 0 end) as AllowFutureDates,
			(Case When (eee.SupportGracePeriodRule = 1 and ee.UseGracePeriodRule = 1) then 2
				When (eee.SupportGracePeriodRule = 1 and ee.UseGracePeriodRule = 0) then 1
				else 0 end) as UseGracePeriodRule, GracePeriodWaitingRuleID
			from '+ltrim(@CampDBName)+'.dbo.EmployersEvents ee 
			INNER JOIN  '+ltrim(@CampDBName)+'.dbo.eeEvents eee ON ee.eeEventsID = eee.eeEventsID 
			INNER JOIN  '+ltrim(@CampDBName)+'.dbo.Employers e ON e.EmployersID = ee.EmployersID 
			where ee.EmployersID = '+ltrim(@EmployersID)+' and ee.eeEventsID = '+ltrim(@eeEventsID)
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

