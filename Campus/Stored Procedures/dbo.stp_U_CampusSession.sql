if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_CampusSession]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_CampusSession]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_U_CampusSession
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

Declare @dbIncName varchar(50), @cmd varchar(1000)

select @dbIncName = IncCampusDatabaseName from eeDatabaseName

set @cmd = 'Update '+ ltrim(@dbIncName) + '.dbo.SessionsSE SET SessionLastAccessed = getdate() Where SessionID = "' + @CampusSessionID +'"'

exec (@cmd)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
