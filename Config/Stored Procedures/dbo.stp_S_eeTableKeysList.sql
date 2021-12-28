SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_eeTableKeysList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeTableKeysList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeTableKeysList]
GO


/****** Object:  Stored Procedure dbo.stp_S_eeTableKeysList    Script Date: 05/01/2002 3:08:18 PM ******/

CREATE Procedure stp_S_eeTableKeysList
	@KeyTypeFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/25/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of eeTableyKeys that will be used in the dropdown.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(500)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select eeTableKeysID,ColumnName from '+ltrim(@CampDBName)+'.dbo.eeTableKeys  Where KeyTypeFlag in (0,2) Order By ColumnName'

	Exec (@cmd)

END





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

