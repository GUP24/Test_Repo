if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_S_PITableColumn]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_PITableColumn]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_S_PITableColumn
	@intNextYearFlag int,
	@CNFServerInfoID int

AS
/********************************************************************************
FOR:		stp_S_PITableColumn
VERSION: 1.0
DATE CREATED:	4/21/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Return the list of Table-Column pairs for Exchange

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

--Begin Test Code
--DECLARE @intNextYearFlag int, @CNFServerInfoID int
--SELECT	@intNextYearFlag = 0, @CNFServerInfoID = 1
--End Test Code

DECLARE @CampDBName varchar(50)
DECLARE @cmd nvarchar(1000)

EXEC stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName OUTPUT

SET @cmd = N'	SELECT	EE_Table_Name + "-" + EE_Column_Name AS TableColumn,
			EE_Column_ID AS ColumnID
		FROM	'+ltrim(@CampDBName)+'.dbo.EE_Column c
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.EE_Table t ON c.EE_Table_ID = t.EE_Table_ID
		WHERE	c.EE_Table_ID NOT IN '

IF (@intNextYearFlag = 0)
	SET @cmd = @cmd + N'(4,5)'
Else
	SET @cmd = @cmd + N'(2,3)'

EXEC sp_executeSQL @cmd

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO