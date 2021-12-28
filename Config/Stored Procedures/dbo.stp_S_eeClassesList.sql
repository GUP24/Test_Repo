SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_eeClassesList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeClassesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeClassesList]
GO


/****** Object:  Stored Procedure dbo.stp_S_eeClassesList    Script Date: 05/01/2002 3:08:17 PM ******/

CREATE Procedure stp_S_eeClassesList
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/15/2002
	Created By		: Yogesh P
	Description		: This procedure returns a List of eeClasses

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(550)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'select eec.eeClassID,convert(varchar(50),eec.eeClassID)'+'+"-"+'+'eec.Name as Name from '+ltrim(@CampDBName)+'.dbo.eeClasses eec order by eec.eeClassID'
--	print @cmd
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

