if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_M_PIThirdPartyInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_PIThirdPartyInfo]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_M_PIThirdPartyInfo
	@strThirdPartyName varchar(100),
	@uIDThirdPartyUniqueID uniqueidentifier,
	@intEmployersID int,
	@intAuditLogonID int,
	@CNFServerInfoID int,
	@intThirdPartyID int = null,
	@RetVal int OUTPUT

AS
/********************************************************************************
FOR:		stp_M_PIThirdPartyInfo
VERSION: 1.0
DATE CREATED:	4/17/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Inserts or Updates a 3rd Party defined for this employer (Exchange Product)

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

-- Begin Test Data
--DECLARE @strThirdPartyName varchar(100),@uIDThirdPartyUniqueID uniqueidentifier,@intEmployersID int,@intAuditLogonID int,@CNFServerInfoID int,@intThirdPartyID int 
--SELECT	@strThirdPartyName = 'UPC-VWB',@uIDThirdPartyUniqueID = 'AA48ADC7-9EDD-4980-9423-0E0CF6306EC3',@intEmployersID = 1,@intAuditLogonID = -2,@CNFServerInfoID = 1,@intThirdPartyID = null
-- End Test Data

DECLARE @CampDBName varchar(50)
DECLARE @cmd nvarchar(500)
DECLARE @paramdef nvarchar(100)

EXEC stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName OUTPUT

IF	(@intThirdPartyID IS NULL)
	BEGIN
		SET @cmd =    N'SELECT	@intThirdPartyID = ISNULL(Max(PI_Third_Party_ID),0) + 1 FROM '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info'
		SET @paramdef = N' @intThirdPartyID int OUTPUT '
		EXEC sp_executeSQL @cmd, @paramdef, @intThirdPartyID OUTPUT

		SET @cmd =    N'INSERT INTO '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info (PI_Third_Party_Name, PI_Third_Party_Unique_ID, 
					PI_Campus_Employers_ID, PI_Audit_Logon_ID, PI_Third_Party_ID)
				VALUES ("'+ltrim(@strThirdPartyName)+'","'+ltrim(@uIDThirdPartyUniqueID)+'",
					'+ltrim(@intEmployersID)+','+ltrim(@intAuditLogonID)+','+ltrim(@intThirdPartyID)+')'
	END
ELSE
	SET @cmd =    N'UPDATE	'+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info
			SET	PI_Third_Party_Name = "'+ltrim(@strThirdPartyName)+'", 
				PI_Third_Party_Unique_ID = "'+ltrim(@uIDThirdPartyUniqueID)+'", 
				PI_Audit_Logon_ID = '+ltrim(@intAuditLogonID)+'
			WHERE 	PI_Third_Party_ID = '+ltrim(@intThirdPartyID)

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