if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_M_PIColumnMap]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_PIColumnMap]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_M_PIColumnMap
	@intEEColumnID int,
	@intEmployersID int,
	@strCampusValue varchar(50),
	@intThirdPartyApplicationID int,
	@strThirdPartyValue varchar(50),
	@intAuditLogonID int,
	@CNFServerInfoID int,
	@intColumnMapID int = null,
	@RetVal int OUTPUT


AS
/********************************************************************************
FOR:		stp_M_PIColumnMap
VERSION: 1.0
DATE CREATED:	4/17/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Inserts or Updates 3rd Party column mapping (Exchange Product)

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

-- Begin Test Data
--DECLARE @intEEColumnID int,@intEmployersID int,@strCampusValue varchar(50),@intThirdPartyApplicationID int,@strThirdPartyValue varchar(50),@intAuditLogonID int,@CNFServerInfoID int,@intColumnMapID int
--SELECT	@intEEColumnID=4,@intEmployersID=24,@strCampusValue='2134',@intThirdPartyApplicationID=1,@strThirdPartyValue ='CI',@intAuditLogonID=-2,@CNFServerInfoID=1,@intColumnMapID=4
-- End Test Data

DECLARE @CampDBName varchar(50)
DECLARE @cmd nvarchar(500)
DECLARE @paramdef nvarchar(100)

EXEC stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName OUTPUT

IF	(@intColumnMapID IS NULL)
	BEGIN
		SET @cmd =    N'SELECT	@intColumnMapID = ISNULL(Max(PI_Column_Map_ID),0) + 1 FROM '+ltrim(@CampDBName)+'.dbo.Exg_Column_Map'
		SET @paramdef = N' @intColumnMapID int OUTPUT '
		EXEC sp_executeSQL @cmd, @paramdef, @intColumnMapID OUTPUT

		SET @cmd =    N'INSERT INTO '+ltrim(@CampDBName)+'.dbo.Exg_Column_Map (EE_Column_ID, PI_Campus_Employers_ID, PI_Campus_Value, 
					PI_Third_Party_Application_ID, PI_Third_Party_Value, PI_Audit_Logon_ID, PI_Column_Map_ID)
				VALUES ('+ltrim(@intEEColumnID)+','+ltrim(@intEmployersID)+',"'+ltrim(@strCampusValue)+'",'+ltrim(@intThirdPartyApplicationID)+',
					"'+ltrim(@strThirdPartyValue)+'",'+ltrim(@intAuditLogonID)+','+ltrim(@intColumnMapID)+')'
	END
ELSE
	SET @cmd =    N'UPDATE	'+ltrim(@CampDBName)+'.dbo.Exg_Column_Map
			SET	PI_Campus_Value = "'+ltrim(@strCampusValue)+'", 
				PI_Third_Party_Value = "'+ltrim(@strThirdPartyValue)+'", 
				PI_Audit_Logon_ID = '+ltrim(@intAuditLogonID)+'
			WHERE 	PI_Column_Map_ID = '+ltrim(@intColumnMapID)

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