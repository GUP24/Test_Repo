SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_LookupDetails    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_LookupDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_LookupDetails]
GO


/****** Object:  Stored Procedure dbo.stp_S_LookupDetails    Script Date: 05/01/2002 3:08:18 PM ******/

CREATE Procedure stp_S_LookupDetails
	@CNFFeatureID int,
	@CNFLookupID int,
	@NYFlag tinyint = 0,
	@EmployersID int,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  3/5/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a specific List of Values for a particular drop down.

	Modification Date	: 4/11/2002
	Modified By		: Yogesh P
	Description		: This Procedure has been modified to take the DomesticPartnerFLag CheckCondition 
**/

/** Test Variable Definition
Declare @CNFFeatureID int
Declare @CNFLookupID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int
Declare @EmployersID int

Set @CNFFeatureID = 28
Set @CNFLookupID = 5
Set @NYFlag = 1
Set @CNFServerInfoID = 1
Set @EmployersID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(3500)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @WhereClause varchar(50)
Declare @DomesticPartnerFlag tinyint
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


Set @WhereClause = ''

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName Output	

	If @CNFLookupID = 5  and @CNFFeatureID IN (12,28)
		BEGIN
			Set @cmd = 'Select @DomesticPartnerFlag = DomesticPartnerFlag from '+ltrim(@CampDBName)+'.dbo.Employers 
						Where EmployersID = '+ltrim(@EmployersID)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @DomesticPartnerFlag tinyint Output '
			Exec sp_executesql @cmd1, @paramdef, @DomesticPartnerFlag Output
		
			If @DomesticPartnerFlag = 0
				Set @WhereClause = 'and CNFCheckLookupID IN (0,2)'
			Else If @DomesticPartnerFlag in (1,2)
				Set @WhereClause = 'and CNFCheckLookupID  IN (1,2)'
			Else
				Set @WhereClause = ' '
		
--		Select @DomesticPartnerFlag

			If @NYFlag = 0
				Set @cmd = 'Select CNFFeatureID,CNFLookupID,CNFCampusID,CNFLookupText,CNFIsDefault
					from CNF_LookupInfo Where CNFFeatureID = '+ltrim(@CNFFeatureID)+' and CNFLookupID = '+ltrim(@CNFLookupID)+' '+ltrim(@WhereClause)
			Else If @NYFlag = 1
				Set @cmd = 'Select CNFNYFeatureID as CNFFeatureID,CNFLookupID,CNFCampusID,CNFLookupText,CNFIsDefault
						from CNF_LookupInfo Where CNFNYFeatureID = '+ltrim(@CNFFeatureID)+' and CNFLookupID = '+ltrim(@CNFLookupID)+' '+ltrim(@WhereClause)
		END
	Else If @CNFLookupID = 4  and @CNFFeatureID IN (12,28)
		BEGIN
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

					If @Val1Count >= 1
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

					If @Val2Count >= 1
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
					If @Val3Count  >= 1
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
					If @Val4Count >=  1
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
					If @Val5Count >= 1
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
					If @Val6Count >= 1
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
					If @Val7Count >=1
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

			If Len(@WhereClause) = 0
				Set @WhereClause = '0'

--	print @WhereClause
			If @NYFlag = 0
				Set @cmd = 'Select CNFLookupInfoID,CNFFeatureID,CNFLookupID,
				(Select Distinct Caption from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where 
					EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID  = 
					Case CNFLookupInfoID When 20 Then 40 When 21 Then 41 When 22 Then 42 When 71 Then 121 When 72 Then 122 When 73 Then 123 When 74 Then 124 End ) as CNFLookupText,
					CNFCampusID,CNFIsDefault
					from CNF_LookupInfo Where CNFFeatureID = '+ltrim(@CNFFeatureID)+' and CNFLookupID = '+ltrim(@CNFLookupID)+ ' and CNFLookupInfoID in ('+ltrim(@WhereClause)+') '
			Else
				Set @cmd = 'Select CNFLookupInfoID,CNFNYFeatureID AS CNFFeatureID,CNFLookupID,
								(Select Distinct Caption from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where 
					EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID  = 
					Case CNFLookupInfoID When 20 Then 61 When 21 Then 63 When 22 Then 62 When 71 Then 95 When 72 Then 96 When 73 Then 97 When 74 Then 98 End) as CNFLookupText,
					CNFCampusID,CNFIsDefault
				from CNF_LookupInfo Where CNFNYFeatureID = '+ltrim(@CNFFeatureID)+' and CNFLookupID = '+ltrim(@CNFLookupID)+'   and CNFLookupInfoID in ('+ltrim(@WhereClause)+') '
				
				
		END
	Else
		BEGIN
			If @NYFlag = 0
				Set @cmd = 'Select CNFFeatureID,CNFLookupID,CNFCampusID,CNFLookupText,CNFIsDefault
					from CNF_LookupInfo Where CNFFeatureID = '+ltrim(@CNFFeatureID)+' and CNFLookupID = '+ltrim(@CNFLookupID)
			Else If @NYFlag = 1
				Set @cmd = 'Select CNFNYFeatureID as CNFFeatureID,CNFLookupID,CNFCampusID,CNFLookupText,CNFIsDefault
						from CNF_LookupInfo Where CNFNYFeatureID = '+ltrim(@CNFFeatureID)+' and CNFLookupID = '+ltrim(@CNFLookupID)
		END
--	print @cmd
	If @CNFFeatureID in (25,37)
		Set @cmd = @cmd + '  Order By CNFLookupText '
	Else
		Set @cmd = @cmd + '  Order By CNFIsDefault Desc '

	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_LookupDetails to configuser
GO

