SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_eeCoverageLevelsList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeCoverageLevelsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeCoverageLevelsList]
GO


/****** Object:  Stored Procedure dbo.stp_S_eeCoverageLevelsList    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure stp_S_eeCoverageLevelsList
	@CNFServerInfoID int,
	@EmployersID int = 0
	WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/26/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of System defined coverages for Campus

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @CNFServerInfoID int
Declare @EmployersID int
--Set @EmployersID = 2
Set @CNFServerInfoID =1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @DomesticPartnerFlag int
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @WhereClause varchar(100)
BEGIN
	SET NOCOUNT ON	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @EmployersID != 0 OR @EmployersID is NOT  NULL
		BEGIN
			Set @cmd = 'Select @DomesticPartnerFlag = DomesticPartnerFlag from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)
--			print @cmd
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @DomesticPartnerFlag int Output '
			Exec sp_executesql @cmd1, @paramdef, @DomesticPartnerFlag Output

			If @DomesticPartnerFlag = 0 
				Set @WhereClause = ' Where eecl.IncludeSpouse IN (0,1) and eecl.IncludeChild IN (0,1) and eecl.IncludeAny IN (0,1) '
			Else
				Set @WhereClause = ' '
		END
	Else
		Set @WhereClause = ' '
	--	Select @DomesticPartnerFlag
		Set @cmd = 'Select eecl.eeCoverageLevelsID,eecl.CoverageLevelDescription from '+ltrim(@CampDBName)+'.dbo.eeCoverageLevels eecl 
					'+ltrim(@WhereClause)+'  Order By CoverageLevelDescription '
--	print @cmd
	Exec (@cmd)

END

--Select eecl.eeCoverageLevelsID,eecl.CoverageLevelDescription from DEV4_Campus.dbo.eeCoverageLevels eecl Order By eeCoverageLevelOrder 


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

