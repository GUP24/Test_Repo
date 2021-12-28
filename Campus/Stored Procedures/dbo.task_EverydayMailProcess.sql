
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE procedure stage.task_EverydayMailProcess

AS

/********************************************************************************
FOR:		Everyday Email Process
CAMPUS VERSION: 6.6
DATE CREATED:	5/16/2005
AUTHOR: 	Carlis Knight

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
02/09/2001	Pradeep Kumar	creation?
10/23/2001	kbeke		Updated to use new asynchronous mail process
01/24/2002	kbeke		updating when/to who we send OE Reminder email
01/28/2002	kbeke		update to who we send OE Over email
05/09/2002	kbeke		new email - Dependent Overage Notification
06/05/02	Subhash		Procedure Encrypted
02/17/2003	Pradeep 	Changed the logic to accomodate New Schema design
04/15/2003	Pradeep		Change the new hire Reminder email to accomodate 
				only person has eligible benefit.
5/23/2005	yogesh		the Benefit Material Reminder email is currently sent out 
				after the ProofRequiredDate has passed while it should be sending out
				this email before the ProofRequiredDate is past based on the number of
				MailReminderDay configured for that email
5/24/2005	yogesh		The MailReminderDay configuration is being changed. It will work as follows.
				The field will be defaulted to 5 if the email is configured as MailReminderDay is required.
				if this field is set to 0 then the email will be sent on the day the condition occurs.
6/18/2009	Subhash		Added Class Eligibility condition for NEW BENEFIT ENROLLMENT TIME EXPIRING email
						QC# 8769
********************************************************************************/

SET NOCOUNT ON

-- Begin variable declaration section
DECLARE	@tblEverydayEmail Table
			(
				eeEmailTypesID int,
				PersonsID int,
				PersonsCoverageID int,
				AppPersonRecordID int,
				AuditLogonID int
			)
-- End variable declaration section

BEGIN
--  Pending Benefit Expired:  5  
	INSERT INTO @tblEverydayEmail (eeEmailTypesID, PersonsID, AppPersonRecordID, AuditLogonID)
		SELECT DISTINCT 5, APC.PersonsID, APC.AppPersonRecordID, -5
				FROM 	AppPersonCoverage APC
					INNER JOIN Persons P ON APC.PersonsID = P.PersonsID 
					INNER JOIN EmployerPersonStatus EPS ON 	P.eePersonStatusID = EPS.eePersonStatusID AND
										P.EmployersID = EPS.EmployersID 
					INNER JOIN EmailTemplates et ON apc.EmployersID = et.EmployersID 
				WHERE 	Datediff(day, ProofRequiredDate, getdate()) = 1 AND 
					ProofSubmissionDate is null AND 
					EPS.ReceiveEmailFlag = 1 AND 
					et.eeEmailTypesID = 5

-- NEW BENEFIT ENROLLMENT TIME EXPIRING :  6  
	INSERT INTO @tblEverydayEmail (eeEmailTypesID, PersonsID, AuditLogonID)
		SELECT DISTINCT 6, P.PersonsID, -5
			FROM   	Persons P 
				INNER JOIN EmployersEvents EE ON P.EmployersID = EE.EmployersID 
				INNER JOIN EmployerPersonStatus EPS ON 	P.eePersonStatusID = EPS.eePersonStatusID AND 
									P.EmployersID = EPS.EmployersID 
				INNER JOIN EmailTemplates ET ON p.EmployersID = ET.EmployersID
				INNER JOIN ClassesOptions clo ON p.eeClassID = clo.eeClassID and p.EmployersID = clo.EmployersID 
			WHERE 	EE.eeEventsID = 1 AND
				EPS.ReceiveEmailFlag = 1 AND
				eeEmailTypesID = 6 AND
				datediff(dd, getdate(), dateadd(dd, ee.GracePeriod, p.HireDate)) = MailReminderDay

--  Pending Benefit Enrollment Material Reminder:   7 
-- changed the datediff clause on this select
	INSERT INTO @tblEverydayEmail (eeEmailTypesID, PersonsID, AppPersonRecordID, AuditLogonID)
		SELECT DISTINCT 7, APC.PersonsID, APC.AppPersonRecordID, -5
			FROM 	AppPersonCoverage APC
				INNER JOIN Persons P ON APC.PersonsID = P.PersonsID 
				INNER JOIN EmployerPersonStatus EPS ON 	P.eePersonStatusID = EPS.eePersonStatusID AND 
									P.EmployersID = EPS.EmployersID 
				INNER JOIN EmailTemplates ET ON APC.EmployersID = ET.EmployersID
			WHERE 	EPS.ReceiveEmailFlag = 1 AND 
				eeEmailTypesID = 7 AND 
				datediff(dd, getdate(),ProofRequiredDate) = MailReminderDay



--  Open Enrollment Reminder:  8  
	INSERT INTO @tblEverydayEmail (eeEmailTypesID, PersonsID, AuditLogonID)
		SELECT DISTINCT 8, p.PersonsID, -5
			FROM 	Persons p 
				INNER JOIN OESchedules oes ON 	P.EmployersID = oes.EmployersID AND 
								p.eeClassID = oes.eeClassID AND 
								P.EmployersLocationID = OES.EMployersLocationID
				INNER JOIN EmployerPersonStatus EPS ON 	P.eePersonStatusID = EPS.eePersonStatusID AND 
									P.EmployersID = EPS.EmployersID 
				INNER JOIN EmailTemplates ET ON p.EmployersID = ET.EmployersID
			WHERE 	EPS.ReceiveEmailFlag = 1 AND 
				eeEmailTypesID = 8 AND 
				datediff(dd, getdate(), oes.EndDate) = MailReminderDay


--- Open Enrollment Begins: 12  -- New Email
	INSERT INTO @tblEverydayEmail (eeEmailTypesID, PersonsID, AuditLogonID)
		SELECT DISTINCT 12, p.PersonsID, -5
			FROM 	Persons p 
				INNER JOIN OESchedules oes ON 	P.EmployersID = oes.EmployersID AND 
								p.eeClassID = oes.eeClassID AND 
								P.EmployersLocationID = OES.EMployersLocationID
				INNER JOIN EmployerPersonStatus EPS ON 	P.eePersonStatusID = EPS.eePersonStatusID AND 
									P.EmployersID = EPS.EmployersID 
				INNER JOIN EmailTemplates ET ON p.EmployersID = ET.EmployersID
			WHERE 	EPS.ReceiveEmailFlag = 1 AND 
				eeEmailTypesID = 12 AND 
				datediff(dd, getdate(), oes.BeginDate) = MailReminderDay

-- Open Enrollment is Over:  9   
	INSERT INTO @tblEverydayEmail (eeEmailTypesID, PersonsID, AuditLogonID)
		SELECT DISTINCT 9, p.PersonsID, -5
			FROM 	Persons p 
				INNER JOIN OESchedules oes ON 	P.EmployersID = oes.EmployersID AND 
								p.eeClassID = oes.eeClassID AND 
								P.EmployersLocationID = OES.EMployersLocationID
				INNER JOIN EmployerPersonStatus EPS ON	P.eePersonStatusID = EPS.eePersonStatusID AND 
								P.EmployersID = EPS.EmployersID 
				INNER JOIN EmailTemplates et ON p.EmployersID = et.EmployersID
			WHERE 	EPS.ReceiveEmailFlag = 1 AND 
				datediff(dd, getdate(), oes.EndDate) = -1 AND 
				et.eeEmailTypesID = 9
						
SELECT 	eeEmailTypesID, PersonsID, PersonsCoverageID, AppPersonRecordID, AuditLogonID
FROM	@tblEverydayEmail

END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
