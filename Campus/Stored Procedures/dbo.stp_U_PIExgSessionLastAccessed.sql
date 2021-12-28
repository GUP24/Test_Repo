if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_PIExgSessionLastAccessed]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_PIExgSessionLastAccessed]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_U_PIExgSessionLastAccessed
@CampusSessionID varchar(50)
AS

/********************************************************************************
FOR:		To Update Campus Session LastAccessed Date
CAMPUS VERSION: 7.33727
DATE CREATED:	3/29/2006
AUTHOR: 	Subhash Darisipudi

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

SET NOCOUNT ON

Update Exg_Session_Info 
Set PI_Session_Last_Accessed = getdate()
Where PI_Campus_Session_ID = @CampusSessionID

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
