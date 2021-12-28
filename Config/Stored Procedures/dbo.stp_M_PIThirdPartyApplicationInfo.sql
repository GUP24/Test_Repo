if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_M_PIThirdPartyApplicationInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_PIThirdPartyApplicationInfo]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_M_PIThirdPartyApplicationInfo
	@intThirdPartyID int,
	@strThirdPartyApplicationName varchar(50),
	@strThirdPartyURL varchar(200),
	@intAuditLogonID int,
	@CNFServerInfoID int,
	@intPIThirdPartyApplicationID int = null,
	@RetVal int OUTPUT

AS
/********************************************************************************
FOR:		stp_M_PIThirdPartyApplicationInfo
VERSION: 1.0
DATE CREATED:	4/17/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Inserts or Updates a 3rd Party application (Exchange Product)

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

-- Begin Test Data
--DECLARE @intThirdPartyID int,@strThirdPartyApplicationName varchar(50),@strThirdPartyURL varchar(200),@intAuditLogonID int,@CNFServerInfoID int,@intPIThirdPartyApplicationID int
--SELECT	@intThirdPartyID=2,@strThirdPartyApplicationName='Plane.biz',@strThirdPartyURL='http://enrollacp.unumprovident.com/Exchange2/ExchangeConnect.asmx',
--	@intAuditLogonID=-2,@CNFServerInfoID=1,@intPIThirdPartyApplicationID=null
--select * from campus.dbo.Exg_Third_Party_Application_Info
-- End Test Data

DECLARE @CampDBName varchar(50)
DECLARE @cmd nvarchar(500)
DECLARE @paramdef nvarchar(100)

EXEC stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName OUTPUT

IF	(@intPIThirdPartyApplicationID IS NULL)
	BEGIN
		SET @cmd =    N'SELECT	@intPIThirdPartyApplicationID = ISNULL(Max(PI_Third_Party_Application_ID),0) + 1 FROM '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Application_Info'
		SET @paramdef = N' @intPIThirdPartyApplicationID int OUTPUT '
		EXEC sp_executeSQL @cmd, @paramdef, @intPIThirdPartyApplicationID OUTPUT

		SET @cmd =    N'INSERT INTO '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Application_Info 
					(PI_Third_Party_Application_Name, PI_Third_Party_URL, PI_Third_Party_ID, PI_Audit_Logon_ID, PI_Third_Party_Application_ID)
				VALUES ("'+ltrim(@strThirdPartyApplicationName)+'","'+ltrim(@strThirdPartyURL)+'",
					'+ltrim(@intThirdPartyID)+','+ltrim(@intAuditLogonID)+','+ltrim(@intPIThirdPartyApplicationID)+')'
	END
ELSE
	SET @cmd =    N'UPDATE	'+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Application_Info
			SET	PI_Third_Party_Application_Name = "'+ltrim(@strThirdPartyApplicationName)+'", 
				PI_Third_Party_URL = "'+ltrim(@strThirdPartyURL)+'", 
				PI_Third_Party_ID = '+ltrim(@intThirdPartyID)+',
				PI_Audit_Logon_ID = '+ltrim(@intAuditLogonID)+'
			WHERE 	PI_Third_Party_Application_ID = '+ltrim(@intPIThirdPartyApplicationID)

EXEC sp_executeSQL @cmd

IF @@RowCount > 0 and @@Error = 0
	SET @RetVal = 0
ELSE	
	SET @RetVal = -1

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO