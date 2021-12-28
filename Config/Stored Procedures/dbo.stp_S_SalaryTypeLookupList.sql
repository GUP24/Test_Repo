SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_SalaryTypeLookupList    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_SalaryTypeLookupList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_SalaryTypeLookupList]
GO


/****** Object:  Stored Procedure dbo.stp_S_SalaryTypeLookupList    Script Date: 05/01/2002 3:08:19 PM ******/

Create Procedure stp_S_SalaryTypeLookupList
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION	
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/26/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the SalaryTypes and Checlks Whether the DynamicColumns Support them

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @CNFServerInfoID int
Declare @NYFlag tinyint
Set @NYFlag = 0
Set @EmployersID = 9
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2500)
Declare @Val1 int
Declare @Val2 int
Declare @Val3 int
Declare @Val4 int
Declare @Val5 int
Declare @Val6 int
Declare @Val7 int

Declare @Val1Count int
Declare @Val2Count int
Declare @Val3Count int
Declare @Val4Count int
Declare @Val5Count int
Declare @Val6Count int
Declare @Val7Count int

Declare @WhereClause varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Set @WhereClause = ''
BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output


	If @NYFlag = 0
		BEGIN
			Set @Val1 = 40
			Set @Val2 = 41
			Set @Val3 = 42
			Set @Val4 = 121
			Set @Val5 = 122
			Set @Val6 = 123
			Set @Val7 = 124
		END
	Else if @NYFlag = 1
		BEGIN
			Set @Val1 = 61
			Set @Val2 = 63
			Set @Val3 = 62
			Set @Val4 = 95
			Set @Val5 = 96
			Set @Val6 = 97
			Set @Val7 = 98
		END	

	If @EmployersID is not NULL AND @EmployersID != 0
		BEGIN	

			Set @cmd = 'Select @Val1Count  = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where
						EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val1)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @Val1Count int Output'
			Exec sp_executesql @cmd1, @paramdef, @Val1Count Output

			If @Val1Count > 1
				BEGIN
					If @WhereClause = ''
						Set @WhereClause = '20'
					Else
						Set @WhereClause = @WhereClause + ',20'
				END
			Set @cmd = ""
			Set @cmd1 = ""
			Set @paramdef = ""

			Set @cmd = 'Select @Val2Count  = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where
						EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val2)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @Val2Count int Output'
			Exec sp_executesql @cmd1, @paramdef, @Val2Count Output

			If @Val2Count > 1
				BEGIN
					If @WhereClause = ''
						Set @WhereClause = '21'
					Else
						Set @WhereClause = @WhereClause + ',21'
				END
			Set @cmd = ""
			Set @cmd1 = ""
			Set @paramdef = ""

			Set @cmd = 'Select @Val3Count  = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where
						EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val3)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @Val3Count int Output'
			Exec sp_executesql @cmd1, @paramdef, @Val3Count Output
			If @Val3Count > 1
				BEGIN
					If @WhereClause = ''
						Set @WhereClause = '22'
					Else
						Set @WhereClause =  @WhereClause + ',22'
				END
			Set @cmd = ""
			Set @cmd1 = ""
			Set @paramdef = ""

			Set @cmd = 'Select @Val4Count  = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where
						EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val4)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @Val4Count int Output'
			Exec sp_executesql @cmd1, @paramdef, @Val4Count Output
			If @Val4Count > 1
				BEGIN
					If @WhereClause = ''
						Set @WhereClause = '71'
					Else
						Set @WhereClause =  @WhereClause + ',71'
				END
			Set @cmd = ""
			Set @cmd1 = ""
			Set @paramdef = ""

			Set @cmd = 'Select @Val5Count  = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where
						EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val5)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @Val5Count int Output'
			Exec sp_executesql @cmd1, @paramdef, @Val5Count Output
			If @Val5Count > 1
				BEGIN
					If @WhereClause = ''
						Set @WhereClause = '72'
					Else
						Set @WhereClause =  @WhereClause + ',72'
				END
			Set @cmd = ""
			Set @cmd1 = ""
			Set @paramdef = ""


			Set @cmd = 'Select @Val6Count  = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where
						EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val6)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @Val6Count int Output'
			Exec sp_executesql @cmd1, @paramdef, @Val6Count Output
			If @Val3Count > 1
				BEGIN
					If @WhereClause = ''
						Set @WhereClause = '73'
					Else
						Set @WhereClause =  @WhereClause + ',73'
				END
			Set @cmd = ""
			Set @cmd1 = ""
			Set @paramdef = ""

			Set @cmd = 'Select @Val7Count  = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where
						EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val7)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @Val7Count int Output'
			Exec sp_executesql @cmd1, @paramdef, @Val7Count Output
			If @Val3Count > 1
				BEGIN
					If @WhereClause = ''
						Set @WhereClause = '74'
					Else
						Set @WhereClause =  @WhereClause + ',74'
				END
			Set @cmd = ""
			Set @cmd1 = ""
			Set @paramdef = ""

		END
	Else
		Set @WhereClause = '0'

--	print @WhereClause
		Set @cmd = 'Select CNFLookupInfoID,CNFFeatureID,CNFLookupID,CNFLookupText,CNFCampusID,CNFIsDefault,
					Case CNFLookupInfoID When 20 then (Select count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns
						Where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val1)+')
					 When 21 then (Select count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns
						Where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val2)+')
					When 22 then (Select count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns
						Where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val3)+') 
					When 71 then (Select count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns
						Where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val4)+') 
					When 72 then (Select count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns
						Where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val5)+') 
					When 73 then (Select count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns
						Where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val6)+') 
					When 74 then (Select count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns
						Where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@Val7)+') End
						as SalaryFlag
					from CNF_LookupInfo Where CNFFeatureID = 12 and CNFLookupID = 4   and CNFLookupInfoID in ('+ltrim(@WhereClause)+') 
						Order By  CNFCampusID'

--	print @cmd
	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

