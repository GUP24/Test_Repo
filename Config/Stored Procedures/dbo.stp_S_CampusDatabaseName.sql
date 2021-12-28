SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_CampusDatabaseName    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_CampusDatabaseName]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_CampusDatabaseName]
GO


/****** Object:  Stored Procedure dbo.stp_CheckBenefitCost    Script Date: 05/01/2002 3:04:34 PM ******/

/****** Object:  Stored Procedure dbo.stp_S_CampusDatabaseName    Script Date: 05/01/2002 3:04:34 PM ******/
Create Procedure stp_S_CampusDatabaseName
	@CNFServerInfoID int,
	@CampDBName varchar(50) Output
as

/**	Creation Date : 2/27/2002	
	Created By : Yogesh P
	Description : This procedure returns the Server Address,DatabaseName and the CurrentServerflag for a given ID 
**/

/** Test Variable Definition

Declare @CampDBName varchar(50)
Declare @CNFServerInfoID int
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @ServerAddress varchar(50)
Declare @DatabaseName varchar(50)
Declare @CurrentServerFlag tinyint

BEGIN
SET NOCOUNT ON
	If Not (@CNFServerInfoID IS NULL) or (@CNFServerInfoID = 0)
		BEGIN
			Select @ServerAddress = CNFServerAddress, @DatabaseName = CNFDatabaseName, @CurrentServerFlag = CNFCurrentServerFlag
				FROM CNF_ServerInformation_SYS Where CNFServerInfoID = @CNFServerInfoID

			If @CurrentServerFlag = 0
				Set @CampDBName = '['+ltrim(@ServerAddress)+'].['+ltrim(@DatabaseName)+']'
			Else
				Set @CampDBName = @DatabaseName
		END
	Else
		Set @CampDBName = ""
END




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

