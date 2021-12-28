if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_PIThirdPartyInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PIThirdPartyInfo]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_S_PIThirdPartyInfo
	@intPIThirdPartyID int,
	@CNFServerInfoID int

AS
/********************************************************************************
FOR:		stp_S_PIThirdPartyInfo
VERSION: 1.0
DATE CREATED:	4/17/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Return a 3rd Party by ID (Exchange Product)

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

-- Begin Test Data
--DECLARE	@intPIThirdPartyID int, @CNFServerInfoID int
--SELECT 	@intPIThirdPartyID =4,@CNFServerInfoID =1
-- End Test Data

DECLARE @CampDBName varchar(50)
DECLARE @cmd nvarchar(500)

EXEC stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName OUTPUT

SET @cmd =    N'SELECT	PI_Third_Party_ID, PI_Third_Party_Name, PI_Third_Party_Unique_ID, PI_Data_Change_Date, CNFFirstName + " " + CNFLastName as LastUpdatedBy
		FROM 	'+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info i
			LEFT OUTER JOIN (CNF_Logon l 
				INNER JOIN CNF_UserInfo u ON l.CNFUserInfoID = u.CNFUserInfoID) ON i.PI_Audit_Logon_ID = l.CNFLogonID
		WHERE 	PI_Third_Party_ID = '+ltrim(@intPIThirdPartyID)

EXEC sp_executeSQL @cmd

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
