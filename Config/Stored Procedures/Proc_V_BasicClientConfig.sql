SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_V_BasicClientConfig]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_V_BasicClientConfig]
GO

Create Procedure stp_V_BasicClientConfig
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 12/9/2002
	Created By		: Yogesh
	Description		: This procedure validates the current client configuration as per Campus requirements

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @NYFlag tinyint
Declare @CNFServerInfoID int

Set @EmployersID = 77
Set @NYFlag = 0
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(8000)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(100)

Declare @RecordCount int
Declare @MessageList varchar(100)
Declare @SysEventName varchar(50),@CusEventName varchar(50),@EventNameList varchar(1000)
Declare @FeatureName varchar(50),@SubFeatureCount int,@FeatureNameList varchar(1000)
Declare @SysName varchar(50),@ColumnCount int, @DisplayOrder int,@Emp1List varchar(1000)
Declare @Emp2List varchar(1000),@Caption varchar(50)

Declare @ConfigFeatureList varchar(1000)
Declare @ConfigStatusID int
Declare @CNFClientID int
Declare @PersonStatusName varchar(50)
Declare @EventName varchar(50),@PSEvList varchar(2000)

Set @EventNameList = ''
Set @FeatureNameList = ''
Set @Emp1List = ''
Set @Emp2List = ''
Set @PSEvList = ''

BEGIN
	SET NOCOUNT ON
	Set @ConfigFeatureList = ' Case CNFMessageNumber When 2001 Then 5 
	When 2002 Then 5 When 2003 Then 10 When 2004 Then 10 When 2005 Then 22 
	When 2006 Then 22 When 2007 Then 9 When 2008 Then 9 When 2009 Then 9
	When 2010 Then 25 When 2011 Then 25 When 2012 Then 57 When 2013 Then 57
	When 2014 Then 7 When 2016 Then 57 When 2017 Then 6 When 2018 Then 6 When 2019 Then 22 Else 0 End '

	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	
	Set @cmd1 = N''+' Select @CNFClientID = convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)
	Set @paramdef = N' @CNFClientID int Output '
	Exec sp_executesql @cmd1,@paramdef,@CNFClientID Output
	
	Select @ConfigStatusID  = CNFConfigStatusID from CNF_ClientSetupInfo Where CNFClientID = ltrim(@CNFClientID)
	
If @NYFlag = 0
	BEGIN
		Set @cmd1 = N''+' Select @RecordCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersLocation Where EmployersID = '+ltrim(@EmployersID)
		Set @paramdef = N' @RecordCount int Output '
		Exec sp_executesql @cmd1,@paramdef,@RecordCount Output

		If @RecordCount  = 0
			Set @MessageList = '(2001'
		Else If @RecordCount > 0
			Set @MessageList = '(2002'

		Set @cmd1 = N''+' Select @RecordCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.Classes Where EmployersID = '+ltrim(@EmployersID)
		Set @paramdef = N' @RecordCount int Output '
		Exec sp_executesql @cmd1,@paramdef,@RecordCount Output

		If @RecordCount  = 0
			Set @MessageList = @MessageList +',2003'
		Else If @RecordCount > 0
			Set @MessageList = @MessageList +',2004'

		Set @cmd = 'Declare Csr_Validate_Events Cursor For Select eee.EventName,(Select EmployersEventName from '+ltrim(@CampDBName)+'.dbo.
		EmployersEvents Where EmployersID = '+ltrim(@EmployersID)+' and eeEventsID = eee.eeEventsID) as CusEventName
		from '+ltrim(@CampDBName)+'.dbo.eeEvents eee Where eee.eeEventsID IN (1,57,36,40) '
		Exec (@cmd)

		Open Csr_Validate_Events
		Fetch Next from Csr_Validate_Events into @SysEventName,@CusEventName
		While @@Fetch_Status = 0
			BEGIN
				If @CusEventName is NULL OR @CusEventName = ""
						BEGIN
							If len(@EventNameList) = 0
								Set @EventNameList = ' '+ltrim(@SysEventName)+' '
							Else
								Set @EventNameList = @EventNameList +', '+ltrim(@SysEventName)+' '
						END
				Fetch Next from Csr_Validate_Events into @SysEventName,@CusEventName
			END
		
		Close Csr_Validate_Events
		Deallocate Csr_Validate_Events
		
		If len(@EventNameList) = 0
			Set @MessageList = @MessageList +',2006'
		Else
			Set @MessageList = @MessageList +',2005'

		Set @cmd = 'Declare Csr_Validate_Features Cursor For 	Select eef.Name,	(Select count(*) from '+ltrim(@CampDBName)+'.dbo.eeFeatures eef1 INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef1 
		ON eef1.eeFeaturesID = ef1.eeFeaturesID Where eef1.FeatureBelongToID = eef.eeFeaturesID and	 ef1.EmployersID= '+ltrim(@EmployersID)+' ) as SubFeatureCount	
		From '+ltrim(@CampDBName)+'.dbo.eeFeatures eef Where FeatureBelongToID = 0 and eeFeaturesID in (Select eeFeaturesID from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures Where 
		GroupEmployerID =(Select GroupEmployerID from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = 1) and EmployersID = 0 and eeFeaturesID in (65,66)) '
		Exec (@cmd)

		Open Csr_Validate_Features
		Fetch Next from Csr_Validate_Features into @FeatureName,@SubFeatureCount

		While @@Fetch_Status = 0
			BEGIN
				If @SubFeatureCount  = 0
					If len(@FeatureNameList) = 0
						Set @FeatureNameList = ' '+ltrim(@FeatureName)+' '
					Else
						Set @FeatureNameList = @FeatureNameList+', '+ltrim(@FeatureName)+' '

					Fetch Next from Csr_Validate_Features into @FeatureName,@SubFeatureCount
			END
		
		Close Csr_Validate_Features
		Deallocate Csr_Validate_Features
		
		If len(@FeatureNameList) = 0
			BEGIN
				Set @cmd1 = N''+' Select @RecordCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersFeatures ef INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeFeatures eef ON
				ef.eeFeaturesID = eef.eeFeaturesID and ef.EmployersID = '+ltrim(@EmployersID)+' and eef.CategoryID = 2'
				Set @paramdef = N' @RecordCount int Output '
				Exec sp_executesql @cmd1,@paramdef,@RecordCount Output

				If @RecordCount = 0
					Set @MessageList = @MessageList +',2009'
				Else
					Set @MessageList = @MessageList +',2008'
			END
		Else
			Set @MessageList = @MessageList +',2007'

		Set @cmd1 = N''+' Select @RecordCount = count(*) from '+ltrim(@CampDBName)+'.dbo.PayCycle Where EmployersID = '+ltrim(@EmployersID)
		Set @paramdef = N' @RecordCount int Output '
		Exec sp_executesql @cmd1,@paramdef,@RecordCount Output

		If @RecordCount = 0
			Set @MessageList = @MessageList +',2010'
		Else
			Set @MessageList = @MessageList +',2011'

		
		Set @cmd = 'Declare Csr_Validate_Profile Cursor For Select eed.Name,(Select CNFCaption from CNF_DynamicColumns Where CNFEmployersID= '+ltrim(@EmployersID)+' and CNFeeDynamicColumnsID = eed.eeDynamicColumnsID) as Caption,
		(Select CNFColumnOrder from CNF_DynamicColumns Where CNFEmployersID= '+ltrim(@EmployersID)+' and CNFeeDynamicColumnsID = eed.eeDynamicColumnsID) as DisplayOrder,
		(Select count (*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID= eed.eeDynamicColumnsID) as ColumnCount
		from '+ltrim(@CampDBName)+'.dbo.eeDynamicColumns eed Where eed.RequiredFlag = 1 and eed.eeDynamicTablesID = 1'
		Exec (@cmd)
		
		Open Csr_Validate_Profile
		Fetch Next from Csr_Validate_Profile into @SysName,@Caption,@DisplayOrder,@ColumnCount
		
		While @@Fetch_Status = 0
			BEGIN
				If @ColumnCount > 0
					BEGIN
						If @DisplayOrder = 0
							BEGIN
								If len(@Emp1List) = 0
									Set @Emp1List = ' '+ltrim(@Caption)+' '
								Else
									Set @Emp1List = @Emp1List+', '+ltrim(@Caption)+' '
							END
						Else If @DisplayOrder is NULL
							BEGIN
								If len(@Emp1List) = 0
									Set @Emp1List = ' '+ltrim(@SysName)+' '
								Else
									Set @Emp1List = @Emp1List+', '+ltrim(@SysName)+' '
							END
					END
				Else If @ColumnCount   = 0
					BEGIN
						If @DisplayOrder = 0
							BEGIN
								If len(@Emp1List) = 0
									Set @Emp1List = ' '+ltrim(@Caption)+' '
								Else
									Set @Emp1List = @Emp1List+', '+ltrim(@Caption)+' '
							END
						Else If @DisplayOrder is NULL
							BEGIN
								If len(@Emp1List) = 0
									Set @Emp1List = ' '+ltrim(@SysName)+' '
								Else
									Set @Emp1List = @Emp1List+', '+ltrim(@SysName)+' '
							END
						Else If @DisplayOrder > 0
							BEGIN
								If len(@Emp2List) = 0
									Set @Emp2List = ' '+ltrim(@Caption)+' '
								Else
									Set @Emp2List = @Emp2List+', '+ltrim(@Caption)+' '
							END
					END
				Fetch Next from Csr_Validate_Profile into @SysName,@Caption,@DisplayOrder,@ColumnCount
			END

		Close Csr_Validate_Profile
		Deallocate Csr_Validate_Profile
		
		If len(@Emp1List) = 0 and len(@Emp2List) = 0
			Set @MessageList = @MessageList +',2013'
		Else
			BEGIN
				If len(@Emp1List) > 0
					Set @MessageList = @MessageList +',2012'
				If len(@Emp2List) > 0
					Set @MessageList = @MessageList +',2014'
			END
		
		Set @cmd1 = N''+' Select @RecordCount = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where eeDynamicColumnsID in (40,41,42,121,122,123,124) and
		EmployersID = '+ltrim(@EmployersID)
		Set @paramdef = N' @RecordCount int Output '
		Exec sp_executesql @cmd1,@paramdef,@RecordCount Output
		
		If @RecordCount  = 0
			Set @MessageList = @MessageList +',2016'

		Set @cmd1 = N''+' Select @RecordCount = count(*) from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin Where EmployersID = '+ltrim(@EmployersID)+'
		 and EmployersLocationID in (Select EmployersLocationID from '+ltrim(@CampDBName)+'.dbo.EmployersLocation WHere EmployersID = '+ltrim(@EmployersID)+')'
		Set @paramdef = N' @RecordCount int Output '
		Exec sp_executesql @cmd1,@paramdef,@RecordCount Output
		
		If @RecordCount = 0
			Set @MessageList = @MessageList+',2017'
		Else
			Set @MessageList = @MessageList+',2018'


		Set @cmd = ' Declare Csr_EventPersonStatus Cursor For Select eps.PersonStatusName,
		(Select EventName from '+ltrim(@CampDBName)+'.dbo.eeEvents Where eeEventsID  = cse.CNFeeEventsID and
		(Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersEvents Where eeEventsID= cse.CNFeeEventsID and
		EmployersID = '+ltrim(@EmployersID)+') = 0) as EventName from
		CNF_StatusEvents cse INNER JOIN '+ltrim(@CampDBName)+'.dbo.EmployerPersonStatus eps 
		ON cse.CNFeePersonStatusID = eps.eePersonStatusID	Where eps.EmployersID  = '+ltrim(@EmployersID)+' and 
		(Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmployersEvents Where eeEventsID= cse.CNFeeEventsID and
		EmployersID = '+ltrim(@EmployersID)+') = 0 '
		
		Exec (@cmd)
		Open Csr_EventPersonStatus
		Fetch Next from Csr_EventPersonStatus into @PersonStatusName,@EventName
		While @@Fetch_Status = 0
			BEGIN
				If len(@PSEvList) = 0
					Set @PSEvList = char(13)+''+ltrim(@PersonStatusName)+'(EventName = '+ltrim(@EventName)+')'
				Else
					Set @PSEvList = @PSEvList + char(13)+ ' '+ltrim(@PersonStatusName)+'(EventName = '+ltrim(@EventName)+')'
				
				Fetch Next from Csr_EventPersonStatus into @PersonStatusName,@EventName
			END
			Close Csr_EventPersonStatus
			Deallocate Csr_EventPersonStatus
			
			If len(@PSEvList) > 0
				Set @MessageList = @MessageList + ',2019'
			
	END
Else If @NYFlag = 1
	BEGIN
		Set @ConfigFeatureList = ' Case CNFMessageNumber 
		When 2010 Then 37 When 2011 Then 37 When 2012 Then 62 When 2013 Then 62
		When 2014 Then 27 When 2016 Then 62 Else 0 End '

		Set @cmd1 = N''+' Select @RecordCount = count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearPayCycle Where EmployersID = '+ltrim(@EmployersID)
		Set @paramdef = N' @RecordCount int Output '
		Exec sp_executesql @cmd1,@paramdef,@RecordCount Output

		If @RecordCount = 0
			Set @MessageList = '(2010'
		Else
			Set @MessageList = '(2011'

		Set @cmd = 'Declare Csr_Validate_Profile Cursor For Select eed.Name,(Select CNFCaption from CNF_DynamicColumns Where CNFEmployersID= '+ltrim(@EmployersID)+' and CNFeeDynamicColumnsID = eed.eeDynamicColumnsID) as Caption,
		(Select CNFColumnOrder from CNF_DynamicColumns Where CNFEmployersID= '+ltrim(@EmployersID)+' and CNFeeDynamicColumnsID = eed.eeDynamicColumnsID) as DisplayOrder,
		(Select count (*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID= eed.eeDynamicColumnsID) as ColumnCount
		from '+ltrim(@CampDBName)+'.dbo.eeDynamicColumns eed Where eed.RequiredFlag = 1 and eed.eeDynamicTablesID = 2'
		Exec (@cmd)
		
		Open Csr_Validate_Profile
		Fetch Next from Csr_Validate_Profile into @SysName,@Caption,@DisplayOrder,@ColumnCount
		
		While @@Fetch_Status = 0
			BEGIN
				If @ColumnCount > 0
					BEGIN
						If @DisplayOrder = 0
							BEGIN
								If len(@Emp1List) = 0
									Set @Emp1List = ' '+ltrim(@Caption)+' '
								Else
									Set @Emp1List = @Emp1List+', '+ltrim(@Caption)+' '
							END
						Else If @DisplayOrder is NULL
							BEGIN
								If len(@Emp1List) = 0
									Set @Emp1List = ' '+ltrim(@SysName)+' '
								Else
									Set @Emp1List = @Emp1List+', '+ltrim(@SysName)+' '
							END
					END
				Else If @ColumnCount   = 0
					BEGIN
						If @DisplayOrder = 0
							BEGIN
								If len(@Emp1List) = 0
									Set @Emp1List = ' '+ltrim(@Caption)+' '
								Else
									Set @Emp1List = @Emp1List+', '+ltrim(@Caption)+' '
								END
						Else If @DisplayOrder is NULL
							BEGIN
								If len(@Emp1List) = 0
									Set @Emp1List = ' '+ltrim(@SysName)+' '
								Else
									Set @Emp1List = @Emp1List+', '+ltrim(@SysName)+' '
							END
						Else If @DisplayOrder > 0
							BEGIN
								If len(@Emp2List) = 0
									Set @Emp2List = ' '+ltrim(@Caption)+' '
								Else
									Set @Emp2List = @Emp2List+', '+ltrim(@Caption)+' '
							END
					END
				Fetch Next from Csr_Validate_Profile into @SysName,@Caption,@DisplayOrder,@ColumnCount
			END

		Close Csr_Validate_Profile
		Deallocate Csr_Validate_Profile
		
		If len(@Emp1List) = 0 and len(@Emp2List) = 0
			Set @MessageList = @MessageList +',2013'
		Else
			BEGIN
				If len(@Emp1List) > 0
					Set @MessageList = @MessageList +',2012'
				If len(@Emp2List) > 0
					Set @MessageList = @MessageList +',2014'
			END
		
		Set @cmd1 = N''+' Select @RecordCount = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where eeDynamicColumnsID in (61,62,63,95,96,97,98) and
		EmployersID = '+ltrim(@EmployersID)
		Set @paramdef = N' @RecordCount int Output '
		Exec sp_executesql @cmd1,@paramdef,@RecordCount Output
		
		If @RecordCount  = 0
			Set @MessageList = @MessageList +',2016'
		
	END		
	

	
	
		Set @MessageList = @MessageList +')'
		
		Set @cmd1 = N''+' Select @RecordCount  = count(*) from CNF_CopyMessages_SYS Where CNFMessageNumber in '+ltrim(@MessageList)+' and
			CNFMessageType = 1'
		Set @paramdef = N' @RecordCount int Output '
		Exec sp_executesql @cmd1,@paramdef,@RecordCount Output
		
		Update CNF_ClientSetupInfo
			Set CNFConfigStatusID  = Case ltrim(@NYFlag) 
				When 0 Then 
					Case ltrim(@RecordCount) 
						When 0 Then Case ltrim(@ConfigStatusID)
							When 1 Then 2 When 2 Then 2 When 3 Then 4 When 4 Then 4 	END
						Else	Case ltrim(@ConfigStatusID)
							When 1 Then 1 When 2 Then 1 When 3 Then 3 When 4 Then 3	END
						END
				When 1 Then
					Case ltrim(@RecordCount) 
						When 0 Then Case ltrim(@ConfigStatusID)
							When 1 Then 3 When 2 Then 4 When 3 Then 3 When 4 Then 4 	END
						Else Case ltrim(@ConfigStatusID)
							When 1 Then 1 When 2 Then 2 When 3 Then 1 When 4 Then 2	END
						END
				END
		Where CNFClientID  = @CNFClientID
		print ltrim(@PSEvList)
		Set @cmd = 'Select CNFMessageNumber as MessageNumber,CNFMessageType as MessageType,
		Case CNFMessageType When 1 Then "Error" When 3 Then "Information" When 2 then "Warning" End as SeverityLevel,
		Case CNFMessageNumber When 2005 Then replace(CNFMessage,"@EventsList","'+ltrim(@EventNameList )+'")
		When 2007 Then replace(CNFMessage,"@FeaturesList","'+ltrim(@FeatureNameList)+'") 
		When 2012 Then replace(CNFMessage,"@Emp1List","'+ltrim(@Emp1List)+'") 
		When 2014 Then replace(CNFMessage,"@Emp2List","'+ltrim(@Emp2List)+'")
		When 2019 Then replace(CNFMessage,"@PSEvList","'+ltrim(@PSEvList)+'")  Else CNFMessage  End as Message,
		(Select CNFFeatureID from CNF_Features_SYS Where CNFFeatureID = '+ltrim(@ConfigFeatureList)+' ) as FeatureID,
		(Select CNFFeatureName from CNF_Features_SYS Where CNFFeatureID = '+ltrim(@ConfigFeatureList)+' ) as FeatureName,
		(Select CNFURLPageName from CNF_Features_SYS Where CNFFeatureID = '+ltrim(@ConfigFeatureList)+' ) as FeatureURL,
		(Select CNFFunctionalityID from CNF_StepInformation_SYS  Where CNFStepInformationID  = 
			(Select CNFStepInformationID from CNF_Features_SYS Where CNFFeatureID = '+ltrim(@ConfigFeatureList)+' )) as FunctionalityID
		from CNF_CopyMessages_SYS Where CNFMessageNumber in '+ltrim(@MessageList)+' Order By MessageNumber'

		Exec (@cmd)		
	
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_V_BasicClientConfig to configuser
GO
 

