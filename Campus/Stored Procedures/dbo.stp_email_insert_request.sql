
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_email_insert_request]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_email_insert_request]
GO
SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Email_DependentMissingSSN
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
10/08/2001	kbeke		accepts values needed to insert a new email request. inserts into the email request table. 
				Returns -1 if there is an error or the new EmailRequestID
03/12/2002	sdarisipudi	Modified for AuditLogonID. table field was changed from NULL to NOT NULL

05/09/2002	kbeke		added optional parameter DependentsID ... needed for some email types
06/06/02	sdarisipudi	Procedure Encrypted
02/17/2003	Pradeep		If Email configured for Employer than generate else do not.
03/16/2004	yogesh			added new parameters to the stored procedure and the insert statement.
05/23/2005	yogesh		changed code to handle the case in one insert statement
********************************************************************************/
CREATE procedure dbo.stp_email_insert_request
(
    @EmailTypeID int,
    @PersonsID int,
    @PersonsCoverageID int,
    @AppPersonRecordID int,
    @ToRecipient varchar(255) = Null,
    @ccRecipient varchar(255) = Null,
    @bccRecipient varchar(255) = Null,
    @AuditLogonID int ,
    @EmailRequestID int output,
    @DependentsID int = null,
    @ProductsID int = null,
    @OptionsID int = null,
    @NYFlag tinyint = null
)

as

Declare @EmailTypeFlag Int

Set @EmailRequestID = -1
Begin
	SET NOCOUNT ON
	Select	@EmailTypeFlag = EmailTypeFlag
	from eeEmailTypes where eeEmailtypesID = @EmailTypeID

	If @EmailTypeFlag = 1 OR (@EmailTypeFlag = 0 and Exists (Select * from Persons p 
								INNER JOIN EmailTemplates ET ON p.EmployersID = et.EmployersID
								Where p.PersonsID = @PersonsID and eeEmailTypesID = @EmailTypeID))
		Begin
			select @EmailRequestID = isnull(max(EmailRequestID), 0) + 1 from EmailRequests

			Insert into EmailRequests (	EmailRequestID, eeEmailTypeID, PersonsID, PersonsCoverageID, AppPersonRecordID,
							DependentsID, ToRecipient, ccRecipient, bccRecipient, EnteredTime, SentFlag, AuditLogonID,
							ProductsID,OptionsID,NYFlag
								)
			Values	(	@EmailRequestID, @EmailTypeID, @PersonsID, @PersonsCoverageID, @AppPersonRecordID, 
					@DependentsID, @ToRecipient, @ccRecipient, @bccRecipient, getdate(), 0, @AuditLogonID,
					@ProductsID,@OptionsID,@NYFlag
					)

			if @@error <> 0
				set @EmailRequestID = -1
			
			-- Handles the DependentCoverage update for Overage dependent
			If (@EmailTypeID in (14,15)) AND @PersonsCoverageID > 0 AND @DependentsID > 0
				Begin
					Update DependentCoverage 
						Set OverageCoverageFlag = 3
					Where	DependentsID = @DependentsID and
						PersonsCoverageID = @PersonsCoverageID
				End
		End
End



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
