if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_D_PIThirdPartyInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_PIThirdPartyInfo]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_D_PIThirdPartyInfo
	@intThirdPartyID int,
	@CNFServerInfoID int,
	@ReturnCode int OUTPUT

AS
/********************************************************************************
FOR:		stp_D_PIThirdPartyInfo
VERSION: 1.0
DATE CREATED:	4/17/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Deletes a 3rd Party defined for this employer (Exchange Product)

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

-- Begin Test Data

-- End Test Data

DECLARE @CampDBName varchar(50)
DECLARE @cmd nvarchar(250)
SET	@ReturnCode = -1

EXEC stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName OUTPUT

SET @cmd =    N'DELETE	FROM '+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info
		WHERE 	PI_Third_Party_ID = '+ltrim(@intThirdPartyID)

EXEC sp_executeSQL @cmd

If @@Error = 0  AND @@RowCount > 0
	SET @ReturnCode = 0

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO