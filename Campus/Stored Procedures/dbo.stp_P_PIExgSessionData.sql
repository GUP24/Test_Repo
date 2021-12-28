if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_P_PIExgSessionData]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_P_PIExgSessionData]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_P_PIExgSessionData
@CampusSessionID varchar(50),
@strExgSSID varchar(200),
@strExgURL varchar(200),
@intPersonsID int,
@intEventsID int,
@intAuditLogonID int,
@intEmployersID int,
@intProductsID int,
@strNextStepURL varchar(200)

AS

/********************************************************************************
FOR:		To Save or Update Exchange Session Information
CAMPUS VERSION: 7.33727
DATE CREATED:	3/29/2006
AUTHOR: 	Subhash Darisipudi

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

if exists(Select * from Exg_Session_Info Where PI_Campus_Session_ID = @CampusSessionID)
begin
	Update 	Exg_Session_Info
	Set 	PI_Session_ID = @strExgSSID,
		PI_Session_URL = @strExgURL,
		PI_Campus_Persons_ID = @intPersonsID,
		PI_Campus_Events_ID = @intEventsID,
		PI_Session_Last_Accessed = getdate(),
		PI_EmployersID = @intEmployersID,
		PI_ProductsID = @intProductsID,
		PI_NextStepURL = @strNextStepURL,
		PI_Data_Change_Date = getdate(),
		PI_Audit_Logon_ID = @intAuditLogonID
	Where	PI_Campus_Session_ID = @CampusSessionID

end
else
begin
	Insert Into Exg_Session_Info
	Values(@CampusSessionID, @strExgSSID, @strExgURL, @intPersonsID, @intEventsID, getdate(),@intEmployersID, @intProductsID, @strNextStepURL, 
		getdate(),@intAuditLogonID)
end


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO