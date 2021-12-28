SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_eeAgeFieldList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeAgeFieldList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeAgeFieldList]
GO


/****** Object:  Stored Procedure dbo.stp_S_eeAgeFieldList    Script Date: 05/01/2002 3:08:17 PM ******/

CREATE Procedure stp_S_eeAgeFieldList
	@AgeTypeFlag tinyint,
	@CNFServerInfoID int
	WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/15/2002
	Created By		: Yogesh P
	Description		: This procedure returns a List of  eeAgeField List based on the AgeField flag

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(700)
Declare @WhereClause varchar(100)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @AgeTypeFlag = 0
		Set @WhereClause = ' and AgeFieldID != 0 '
	Else
		Set @WhereClause = ''
	Set @cmd = 'Select AgeFieldID,AgeFieldName from '+ltrim(@CampDBName)+'.dbo.eeAgeField Where AgeTypeFlag in ('+ltrim(@AgeTypeFlag)+',2) '+ltrim(@WhereClause)+' Order By AgeFieldID '
--	print @cmd

	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_eeAgeFieldList to configuser
GO
 

