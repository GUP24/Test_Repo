if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_PIThirdPartyInfoList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PIThirdPartyInfoList]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_S_PIThirdPartyInfoList
	@intEmployersID int,
	@CNFServerInfoID int

AS
/********************************************************************************
FOR:		stp_S_PIThirdPartyInfoList
VERSION: 1.0
DATE CREATED:	4/17/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Return the list of 3rd Parties defined for this employer (Exchange Product)

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

-- Begin Test Data
--DECLARE	@intEmployersID int, @CNFServerInfoID int
--SELECT 	@intEmployersID =161,@CNFServerInfoID =1
-- End Test Data

DECLARE @CampDBName varchar(50)
DECLARE @cmd nvarchar(250)

EXEC stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName OUTPUT

SET @cmd =    N'SELECT	PI_Third_Party_ID, PI_Third_Party_Name
		FROM 	'+ltrim(@CampDBName)+'.dbo.Exg_Third_Party_Info 
		WHERE 	PI_Campus_Employers_ID = '+ltrim(@intEmployersID)

EXEC sp_executeSQL @cmd

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO