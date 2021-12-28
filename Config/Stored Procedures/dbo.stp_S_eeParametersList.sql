SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_eeParametersList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeParametersList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeParametersList]
GO


/****** Object:  Stored Procedure dbo.stp_S_eeParametersList    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_eeParametersList
	@CNFServerInfoID int
	WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/4/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of Parameters 

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @CNFServerInfoID int
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select eep.eeParametersID,eep.ParameterName,eep.ParameterDescription,
				eep.DependsOn as DepParameter1,
				eep.DependsOn1 as DepParameter2,
				eep.DependsOn2 as DepParameter3
				from '+ltrim(@CampDBName)+'.dbo.eeParameters eep Order By eep.ParameterName'

	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

