Create Procedure stage.sp_BATL_Archive_4230
	(
		@IntClientID     Int,
		@IntJobID      Int,
		@IntSystemID    Int,
		@IntDirectionFlag   Int,
		@IntPrintSQLOnly    Int = 0
	)

As Begin

	/******************************************************************
	Purpose : This procedure will archive the DataIO Tables for job 4230
	(including Client, Member, but not ESO and 834 Tables)

	Inputs : mapClientID
	mapJobID
	mapSystemID
	mapDirectionFlag

	Returns : None

	Authors : Sean Macklin 16-Apr-2018

	History : Copied From sp_BATL_Archive


	Notes :

	*******************************************************************/

	Declare @IntError Int
	Declare @varMessage VarChar(2000)
	Declare @varSPName VarChar(100)

	Declare @varLogMsg VarChar(500)
	Declare @vcRegValue VarChar(255)
	Declare @IntJobRunLogID Int
	Declare @IntTestMode Int

	Declare @varTableId Int
	Declare @varTableName VarChar(100)
	Declare @varArchiveTableName VarChar(100)
	Declare @varHistoryTableName VarChar(100)
	Declare @varTermedChangedFlag Char(5)
	Declare @recordCount Int
	Declare @recordPosition Int
	Declare @recordColumnCount Int
	Declare @recordColumnPosition Int
	Declare @recordIDCount Int
	Declare @recordIDPosition Int
	Declare @varIDField VarChar(100)
	Declare @varField VarChar(100)
	Declare @IntxType Int
	Declare @varSQLInsUpd VarChar(MAX)
	Declare @varSQLSelect VarChar(MAX)
	Declare @varSQLFrom VarChar(MAX)
	Declare @varSQLWhere VarChar(MAX)
	Declare @varSQL VarChar(MAX)
	Declare @varSQLDel VarChar(MAX)
	Declare @varSQLIns VarChar(MAX)
	Declare @varJoinFields VarChar(MAX)
	Declare @varSelectStatement VarChar(MAX)
	Declare @varSelectStatement2 VarChar(MAX)
	Declare @varFieldChangeList VarChar(MAX)
	Declare @bitCustomTablesDefined bit = 0
	Declare @DuplicatesError VarChar(255)

	Declare @dtStart datetime
	Declare @dtEnd datetime
	Declare @IntRowCount Int
	Declare @sSQL NVarChar(max)
	Declare @HasRecords Int

	Set @varSPName = 'sp_BATL_Archive'

	Set @varLogMsg = 'Beginning sp_BATL_Archive'
	Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	Begin Try

		Set @varLogMsg = 'Get CurrentJobRunLogID'

		Exec sp_mapGetDBRegValue @IntClientID,
								@IntJobID,
								'CurrentJobRunLogID',
								@vcRegValue Output

		Set @IntJobRunLogID = @vcRegValue

		Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		Set @varLogMsg = 'Get TestMode flag'

		Select @IntTestMode = TestMode
		From mapJobsPrefs
		Where mapJobsID = @IntJobID

		Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		If @IntTestMode = 0
		Begin
			-- Get the List of Tables to Archive
			Set @varLogMsg = 'Temp Table: all DataIO Tables'

			Create Table #tmpTables (recordPosition Int Identity(1,1), TableId Int, TableName VarChar(100), ArchiveTableName VarChar(100), HistoryTableName VarChar(100),TermedChangedFlag Char(5),CustomTablesDefined Bit)

			Insert Into #tmpTables (TableId,TableName, ArchiveTableName, HistoryTableName,TermedChangedFlag,CustomTablesDefined)
			Select Distinct
				mapTablesId,
				TableName,
				ArchiveTableName,
				HistoryTableName,
				TermedChangedFlag,
				CustomTablesDefined
			From
				fn_get_mapTablesToArchive(@IntJobID)

			Select @recordCount = Count(*), @recordPosition = 1 From #tmpTables

			If Exists (Select 1 From #tmpTables Where CustomTablesDefined = 1)
				Set @bitCustomTablesDefined = 1

			-- Loop through all the Tables
			While (@recordPosition <= @recordCount)
			Begin
				-- Get TableNames, ArchiveTableNames, and HistoryTableNames
				Set @varLogMsg = 'Get TableId,TableName, ArchiveTableName, HistoryTableName, and TermedChangedFlag'

				Select	@varTableId = TableId,
						@varTableName = TableName,
						@varArchiveTableName = ArchiveTableName,
						@varHistoryTableName = HistoryTableName,
						@varTermedChangedFlag = TermedChangedFlag
				From #tmpTables
				Where recordPosition = @recordPosition

				If (@bitCustomTablesDefined = 0)
				Begin
					Set @HasRecords = 0
					Set @sSQL = 'Select @HasRecords = 1 Where Exists (Select mapJobId From ' + @varTableName + ' Where mapJobId = ' +Cast (@IntJobID As VarChar) + ')'
					Exec sp_Executesql @sSQL, N'@HasRecords Int Output', @HasRecords Output

					If @varHistoryTableName Is Not Null And @HasRecords = 0
					Begin
						Set @sSQL = 'Select @HasRecords = 1 Where Exists (Select mapJobId From ' + @varHistoryTableName + ' Where mapJobID = ' +Cast (@IntJobID As VarChar) + ')'
						Exec sp_Executesql @sSQL, N'@HasRecords Int Output', @HasRecords Output
					End
				End

				If (@varArchiveTableName Is Not Null And (@HasRecords = 1 Or @bitCustomTablesDefined = 1))

				Begin

					Set @varLogMsg = 'Starting Archive for Table:' + @varTableName
					If @IntPrintSQLOnly = 1
					Begin
						Set @varLogMsg = 'Print Archive SQL for Table:' + @varTableName
					End
					Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

					Create Table #tmpColumns (recordPosition Int identity(1,1), Name VarChar(100), xType Int)
					Create Table #tmpIDFields (recordIDPosition Int identity(1,1), IDField VarChar(100))

					If @varTableName = 'DataIOClientBenefitClass'
						Insert Into #tmpIDFields (IDField)
						Select 'mapClientID'
						Union ALL
						Select 'BenefitClassID'
					If @varTableName = 'DataIOClientBenefitPlan'
						Insert Into #tmpIDFields (IDField)
						Select 'mapClientID'
						Union ALL
						Select 'PlanID'
					If @varTableName = 'DataIOClientDepartment'
						Insert Into #tmpIDFields (IDField)
						Select 'mapClientID'
						Union ALL
						Select 'DepartmentID'
					If @varTableName = 'DataIOClientDivision'
						Insert Into #tmpIDFields (IDField)
						Select 'mapClientID'
						Union ALL
						Select 'DivisionID'
					If @varTableName = 'DataIOClientLocation'
						Insert Into #tmpIDFields (IDField)
						Select 'mapClientID'
						Union ALL
						Select 'LocationID'
					If @varTableName = 'DataIOBeneficiaryPercentage'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ProductCode'
					If @varTableName = 'DataIOCoordinationOfBenefit'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'COB_ID'
					If @varTableName = 'DataIOCoordinationOfBenefitAssignment'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'COB_ID'
					If @varTableName = 'DataIOInfoField'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'InfoFieldName'
					If @varTableName = 'DataIOMember'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
					If @varTableName = 'DataIOMemberAdditionalInfo'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
					If @varTableName = 'DataIOMemberCoverage'
						Insert Into #tmpIDFields (IDField)
						Select 'EnrollID'
					If @varTableName = 'DataIOOrgField'
						Insert Into #tmpIDFields (IDField) Select 'MemberID'
						Union ALL
						Select 'OrgFieldName'
					If @varTableName = 'DataIOParentDMTableID'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
					If @varTableName = 'DataIOPremiumPayment'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ProductCode'
					If @varTableName = 'DataIOSalary'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'SalaryName'
						Union ALL
						Select 'SalaryBeginDate'
					If @varTableName = 'DataIOSalaryIllustration'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'

					If @varTableName LIKE 'DataIO834%'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'mapDMTableID'
						Union ALL
						Select 'mapDMTableID'
						Union ALL
						Select 'ProductBAFFCode'
						Union ALL
						Select 'AdditionalInformation'

					If @varTableName = 'DataIOTCSDemo' Insert Into #tmpIDFields (IDField) Select 'EmployeeID'
					If @varTableName = 'DataIOTCSCoverage'
						Insert Into #tmpIDFields (IDField)
						Select 'EmployeeID'
						Union ALL
						Select 'Policy'
						Union ALL
						Select 'Product'
					If @varTableName = 'DataIOTCSDeduction' Insert Into #tmpIDFields (IDField) Select 'EmployeeID'
					If @varTableName = 'DataIOTCSFMLA1' Insert Into #tmpIDFields (IDField) Select 'EmployeeID'
					If @varTableName = 'DataIOTCSFMLA2' Insert Into #tmpIDFields (IDField) Select 'EmployeeID'

					If @varTableName Like 'DataIOGeneric%'
						Insert Into #tmpIDFields (IDField)
						Select 'KeyField1'
						Union ALL
						Select 'KeyField2'
						Union ALL
						Select 'KeyField3'


					If @varTableName = 'DataIOClaim'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOClaimantInfo'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOClaimPayment'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'ClaimPaymentID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOClaimPaymentDetail'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'ClaimPaymentID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOClaimPaymentStatus'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'ClaimPaymentID'
						Union ALL
						Select 'PaymentStatusRecordCreateTimestamp'
						Union ALL
						Select 'BeginRowDate'

					If @varTableName = 'DataIOClaimStatus'

						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOComponentPayee'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'PaymentTypeCode'
						Union ALL
						Select 'ComponentCode'
						Union ALL
						Select 'BeginDate'
						Union ALL
						Select 'SecondaryJurisdictionCode'
						Union ALL
						Select 'PayeeCustomerID'
						Union ALL
						Select 'PayeeInternalSequenceID'
						Union ALL
						Select 'PayeeRecordCreateTimestamp'
						Union ALL
						Select 'AssignorCustomerID'
						Union ALL
						Select 'AssignorInternalSequenceID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOIndividualAgreement'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOIndividualPlan'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'PlanID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOInsuredClaimInfo'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOLTDClaimCoverage'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOSTDClaimCoverage'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union ALL
						Select 'ClaimID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOPolicyDivision'
						Insert Into #tmpIDFields (IDField)
						Select 'PolicyID'
						Union ALL
						Select 'DivisionID'
					If @varTableName = 'DataIOComponentPayeeHst'
						Insert Into #tmpIDFields (IDField)
						Select 'ClaimID'
						Union ALL
						Select 'PaymentTypeCode'
						Union ALL
						Select 'ComponentCode'
						Union ALL
						Select 'BeginDate'
						Union ALL
						Select 'SecondaryJurisdictionCode'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOCustomer'
						Insert Into #tmpIDFields (IDField)
						Select 'CustomerID'
						Union ALL
						Select 'RowCreateDate'
					If @varTableName = 'DataIOOrgName'
						Insert Into #tmpIDFields (IDField)
						Select 'CustomerID'
						Union ALL Select 'BeginRowDate'
					If @varTableName = 'DataIOOverpayment'
						Insert Into #tmpIDFields (IDField)
						Select 'ClaimID'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName = 'DataIOOverpaymentReceipt'
						Insert Into #tmpIDFields (IDField)
						Select 'ClaimID'
						Union ALL
						Select 'OverpaymentRecordCreateTimestamp'
						Union ALL
						Select 'BeginRowDate'
					If @varTableName ='DataIOUnumUnclaimedDeathBenefit'
						Insert Into #tmpIDFields (IDField)
						Select '[UDBA-ADMIN-SOURCE-KEY-IDENTIFI]'
					If @varTableName ='DataIOeEnroll'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
					If @varTableName ='DataIOeEnrollV2'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union all
						Select 'PolicyNumber'
						Union all
						Select 'Division'
						Union all
						Select 'Class'
						Union all
						Select 'mapErrorCode'
					If @varTableName ='DataIOeEnrollV3'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
						Union all
						Select 'PolicyNumber'
						Union all
						Select 'Division'
						Union all
						Select 'Class'
						Union all
						Select 'mapErrorCode'
					If @varTableName IN ('DataIOCaseCustomizationChange','DataIOCaseCustomizationChangeV2')
						Insert Into #tmpIDFields (IDField)
						Select 'SourcePolicyID'
					If @varTableName ='DataIOPolicyCurrent'
						Insert Into #tmpIDFields (IDField)
						Select 'SourcePolicyID' Union All
						Select 'mapRecordType'
					If @varTableName = 'DataIOTCSRecord8'
						Insert Into #tmpIDFields (IDField)
						Select 'EmployeeID'
					If @varTableName IN ('DataIOPayDedDetailAA','DataIOPayDedDetailBB','DataIOPayDedDetailCC')
						Insert Into #tmpIDFields (IDField)
						Select 'PayrollEmployeeID'
						Union ALL
						Select 'Filler1'
					If @varTableName = 'DataIOImportCampera'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
					If @varTableName = 'DataIOImportCamperaV2'
						Insert Into #tmpIDFields (IDField)
						Select 'MemberID'
					If @varTableName = 'DataIOiMaxCustomVBView'
						Insert Into #tmpIDFields (IDField)
						Select 'SourceGroupID'
						Union ALL
						Select 'SourcePolicyID'
					If @varTableName = 'DataIOiMaxColonialPolicyChange'
						Insert Into #tmpIDFields (IDField)
						Select 'SourceGroupID'
						Union ALL
						Select 'SourcePolicyID'

					-- Get field names and their datatypes for the current Table
					Insert Into #tmpColumns (Name, xType)
					Select
						'[' + c.Name + ']',
						c.xtype
					From syscolumns c
					Inner Join sysobjects o
						On	c.ID = o.ID
					Where	o.xtype = 'U'
						And	o.Name = @varTableName
						And	c.Name NOT IN ('mapRecordID', 'mapDataChangeDate', 'mapJobID', 'mapJobRunLogID', 'mapDirectionFlag', 'mapSystemID', 'mapClientID', 'mapErrorCode')

					/**********************************************************************************
					Update the Archive Table with the most Current Data in the Historic Archive Table
					**********************************************************************************/
					Set @varSQLDel = 'DELETE From ' + @varArchiveTableName + ' Where mapJobId=' + CAST(@IntJobID as VarChar) + ' AND mapDirectionFlag=' + CAST(@IntDirectionFlag as VarChar)
					Set @varSQLIns = 'Insert Into ' + @varArchiveTableName + ' Select * From ' + @varHistoryTableName + ' Where mapJobId=' + CAST(@IntJobID as VarChar) + ' AND mapDirectionFlag=' + CAST(@IntDirectionFlag as VarChar) + ' AND mapArchiveIsCurrent=1'

					If (@IntPrintSQLOnly = 1)
					Begin
						Exec sp_PrintVarCharMax @varSQLDel
						Exec sp_PrintVarCharMax @varSQLIns
					End
					Else
					Begin
						Set @dtStart = GETDATE()
						Exec (@varSQLDel)
						Set @IntRowCount = @@ROWCOUNT
						Set @dtEnd = GETDATE()
						Exec sp_Insert_mapJobTableCommandLog @IntJobID, @IntJobRunLogID, 'DELETE', @varSPName, @varArchiveTableName, @IntRowCount, @dtStart, @dtEnd, 'Clear Archive Table'

						Set @dtStart = GETDATE()
						Exec (@varSQLIns)
						Set @IntRowCount = @@ROWCOUNT
						Set @dtEnd = GETDATE()
						Exec sp_Insert_mapJobTableCommandLog @IntJobID, @IntJobRunLogID, 'Insert', @varSPName, @varArchiveTableName, @IntRowCount, @dtStart, @dtEnd, 'Populate Archive Table'
					End

					/**********************************************************************************
					Create a Temporary Table and join the Current DataSet with the Archive DataSet
					**********************************************************************************/

					Create Table #AllRecords
					(
						CurrentDataIORecordID bigInt,
						ArchiveDataIORecordID bigInt,
						Match bit
					)

					--Determine Join Clause
					Set @varJoinFields=NULL
					Select @varJoinFields = COALESCE(@varJoinFields + ' AND ', '') + 'A.' + [IDField] + ' = B.' + [IDField] From #tmpIDFields
					Set @varJoinFields = @varJoinFields + ' AND A.[mapDirectionFlag] = ' + CAST(@IntDirectionFlag AS VarChar)
					Set @varJoinFields = @varJoinFields + ' AND B.[mapDirectionFlag] = ' + CAST(@IntDirectionFlag AS VarChar)
					Set @varJoinFields = @varJoinFields + ' AND A.[mapJobId] = ' + CAST(@IntJobID AS VarChar)
					Set @varJoinFields = @varJoinFields + ' AND B.[mapJobId] = ' + CAST(@IntJobID AS VarChar)

					Set @varFieldChangeList = NULL
					Select @varFieldChangeList = CASE
													WHEN xType IN (106) THEN COALESCE(@varFieldChangeList + ' AND ', '') + 'ISNULL(CONVERT(VarChar, A.' + [Name] + '),'''')=ISNULL(CONVERT(VarChar, B.' + [Name] + '),'''')'
													Else COALESCE(@varFieldChangeList + ' AND ', '') + 'ISNULL(A.' + [Name] + ','''')=ISNULL(B.' + [Name] + ','''')'
												End
					From #tmpColumns

					--Select all records from DataIO Table place in Temp Table
					Set @varSelectStatement = 'Insert Into #AllRecords '
					Set @varSelectStatement = @varSelectStatement + 'Select A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 Else 0 End'
					Set @varSelectStatement = @varSelectStatement + ' From ' + @varTableName + ' As A Left Join ' + @varArchiveTableName + ' AS B'
					Set @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields
					Set @varSelectStatement = @varSelectStatement + ' Where A.[mapJobId] = ' + CAST(@IntJobID AS VarChar)
					Set @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.mapActionCode,''A'') <> ''' + ISNULL(@varTermedChangedFlag,'TC') + ''''


					--Select all records from Archive DataIO Table not in DataIO Table and place in Temp Table
					Set @varSelectStatement2 = 'Insert Into #AllRecords '
					Set @varSelectStatement2 = @varSelectStatement2 + 'Select A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 Else 0 End'
					Set @varSelectStatement2 = @varSelectStatement2 + ' From ' + @varArchiveTableName + ' As A Left Join ' + @varTableName + ' AS B'
					Set @varSelectStatement2 = @varSelectStatement2 + ' On ' + @varJoinFields
					Set @varSelectStatement2 = @varSelectStatement2 + ' Where A.[mapJobId] =' + CAST(@IntJobID AS VarChar)
					Set @varSelectStatement2 = @varSelectStatement2 + ' AND ISNULL(A.mapActionCode,''A'') <> ''' + ISNULL(@varTermedChangedFlag,'TC') + ''''
					Set @varSelectStatement2 = @varSelectStatement2 + ' AND B.[mapJobId] Is Null'

					If (@IntPrintSQLOnly = 0)
					Begin
						Set @dtStart = GETDATE()
						Exec (@varSelectStatement)
						Set @IntRowCount = @@ROWCOUNT
						Exec (@varSelectStatement2)
						Set @IntRowCount = @IntRowCount + @@ROWCOUNT
						Set @dtEnd = GETDATE()
						Exec sp_Insert_mapJobTableCommandLog @IntJobID, @IntJobRunLogID, 'Insert', @varSPName, '#AllRecords', @IntRowCount, @dtStart, @dtEnd, 'Create Temp Result Set Used For Record Comparison'

						If Exists (Select COUNT(CurrentDataIORecordID)From #AllRecords GROUP BY CurrentDataIORecordID HAVING COUNT(CurrentDataIORecordID) > 1 )
						Begin
							Set @DuplicatesError = 'There are duplicate Key Fields ' + @varTableName + ' - the Archiving process cannot be completed for duplicates!'
							RAISERROR(@DuplicatesError,16,1)
						End

						If EXISTS(Select COUNT(ArchiveDataIORecordID)From #AllRecords GROUP BY ArchiveDataIORecordID HAVING COUNT(ArchiveDataIORecordID) > 1 )
						Begin
							Set @DuplicatesError = 'There are duplicate Key Fields ' + @varArchiveTableName + ' - the Archiving process cannot be completed for duplicates!'
							RAISERROR(@DuplicatesError,16,1)
						End

						-- lsh 4/28/16 - Added indexes
						Create index ix_AllRecords_CurrentDataIORecordID on #AllRecords (CurrentDataIORecordID)
						Create index ix_AllRecords_ArchiveDataIORecordID on #AllRecords (ArchiveDataIORecordID)

					End
					Else
					Begin
						Print ('Create Table #AllRecords (CurrentDataIORecordID bigInt,ArchiveDataIORecordID bigInt,Match bit)')
						Exec sp_PrintVarCharMax @varSelectStatement
						Exec sp_PrintVarCharMax @varSelectStatement2
						-- lsh 4/28/16 - Added indexes
						Print ('Create index ix_AllRecords_CurrentDataIORecordID on #AllRecords (CurrentDataIORecordID)')
						Print ('Create index ix_AllRecords_ArchiveDataIORecordID on #AllRecords (ArchiveDataIORecordID)')
					End



					/**********************************************************************************
					Perform the Updates to the History Table
					**********************************************************************************/


					Declare @varSQLUpdateDeletes VarChar(MAX)
					Declare @varSQLUpdateChanges VarChar(MAX)
					Declare @varSQLUpDateNoChange VarChar(MAX)
					Declare @varSQLInsertNewChanged VarChar(MAX)
					Declare @varSQLSelectNewChanged VarChar(MAX)
					Declare @varFieldSelectList VarChar(MAX)
					Declare @varFieldInsertList VarChar(MAX)

					Set @varSQLUpdateDeletes=NULL
					Set @varSQLUpdateChanges=NULL
					Set @varSQLUpDateNoChange=NULL
					Set @varSQLInsertNewChanged=NULL
					Set @varSQLSelectNewChanged=NULL
					Set @varFieldSelectList=NULL
					Set @varFieldInsertList=NULL

					--Update Deletes
					Set @varSQLUpdateDeletes = ' UPDATE H Set H.mapArchiveEndDate = GetDate(),H.mapArchiveIsDeleted=1,H.mapArchiveIsCurrent=0,H.mapArchiveDeleteLogID= ' + CAST(@IntJobRunLogID AS VarChar(10))
					+ ' From ' + @varHistoryTableName + ' H
					INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID
					Where A.ArchiveDataIORecordID Is Not Null AND A.CurrentDataIORecordID IS NULL'


					--Update Changes
					Set @varSQLUpdateChanges = ' UPDATE H Set H.mapArchiveEndDate = GetDate(),H.mapArchiveIsCurrent=0 From ' + @varHistoryTableName + ' H
					INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID
					Where A.ArchiveDataIORecordID Is Not Null AND A.CurrentDataIORecordID Is Not Null AND A.Match=0'

					--Update No Change
					Set @varSQLUpDateNoChange = ' UPDATE H Set H.mapArchiveEndLogID= ' + CAST(@IntJobRunLogID AS VarChar(10))
					+ ' From ' + @varHistoryTableName + ' H
					INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID
					Where A.ArchiveDataIORecordID Is Not Null AND A.CurrentDataIORecordID Is Not Null AND A.Match=1'


					-- New/Changed Records Inserts
					Select @varFieldInsertList = COALESCE(@varFieldInsertList + ',', '') + [Name] From #tmpColumns
					Select @varFieldSelectList = COALESCE(@varFieldSelectList + ',C.', '') + [Name] From #tmpColumns


					Set @varSQLInsertNewChanged = ' Insert Into ' + @varHistoryTableName +
					' (mapArchiveBeginDate, mapJobID, mapJobRunLogID, mapArchiveBeginLogID,mapArchiveEndLogID,mapArchiveIsCurrent,mapArchiveIsDeleted,mapDirectionFlag, mapSystemID, mapClientID, mapErrorCode, '
					+ @varFieldInsertList + ') '

					Set @varSQLSelectNewChanged = '
					Select GetDate(), C.mapJobID, C.mapJobRunLogID,C.mapJobRunLogID,C.mapJobRunLogID,1,0, C.mapDirectionFlag, C.mapSystemID, C.mapClientID, C.mapErrorCode, '
					+ @varFieldSelectList
					+ ' From ' + @varTableName + ' C
					INNER JOIN #AllRecords A ON C.mapRecordId = A.CurrentDataIORecordID
					Where (A.ArchiveDataIORecordID IS NULL AND A.CurrentDataIORecordID Is Not Null) OR
					(A.ArchiveDataIORecordID Is Not Null AND A.CurrentDataIORecordID Is Not Null AND A.Match=0)'

					If (@IntPrintSQLOnly = 0)
					Begin
						Begin Transaction

						Set @dtStart = GETDATE()
						Exec (@varSQLUpdateDeletes)
						Set @IntRowCount = @@ROWCOUNT
						Set @dtEnd = GETDATE()
						Exec sp_Insert_mapJobTableCommandLog @IntJobID, @IntJobRunLogID, 'UPDATE', @varSPName, @varHistoryTableName, @IntRowCount, @dtStart, @dtEnd, 'Update Deleted Records in History Table'

						Set @dtStart = GETDATE()
						Exec (@varSQLUpdateChanges)
						Set @IntRowCount = @@ROWCOUNT
						Set @dtEnd = GETDATE()
						Exec sp_Insert_mapJobTableCommandLog @IntJobID, @IntJobRunLogID, 'UPDATE', @varSPName, @varHistoryTableName, @IntRowCount, @dtStart, @dtEnd, 'Update Changed Records in History Table'

						Set @dtStart = GETDATE()
						Exec (@varSQLUpDateNoChange)
						Set @IntRowCount = @@ROWCOUNT
						Set @dtEnd = GETDATE()
						Exec sp_Insert_mapJobTableCommandLog @IntJobID, @IntJobRunLogID, 'UPDATE', @varSPName, @varHistoryTableName, @IntRowCount, @dtStart, @dtEnd, 'Update Unchanged Records in History Table'

						Set @dtStart = GETDATE()
						Exec (@varSQLInsertNewChanged + @varSQLSelectNewChanged )
						Set @IntRowCount = @@ROWCOUNT
						Set @dtEnd = GETDATE()
						Exec sp_Insert_mapJobTableCommandLog @IntJobID, @IntJobRunLogID, 'Insert', @varSPName, @varHistoryTableName, @IntRowCount, @dtStart, @dtEnd, 'Insert New/Changed Records in History Table'

						Commit Transaction

						Set @dtStart = GETDATE()
						Exec (@varSQLDel)
						Set @IntRowCount = @@ROWCOUNT
						Set @dtEnd = GETDATE()
						Exec sp_Insert_mapJobTableCommandLog @IntJobID, @IntJobRunLogID, 'DELETE', @varSPName, @varArchiveTableName, @IntRowCount, @dtStart, @dtEnd, 'Clear Archive Table'

					End
					Else
					Begin
						Exec sp_PrintVarCharMax @varSQLUpdateDeletes
						Exec sp_PrintVarCharMax @varSQLUpdateChanges
						Exec sp_PrintVarCharMax @varSQLUpDateNoChange
						Exec sp_PrintVarCharMax @varSQLInsertNewChanged
						Exec sp_PrintVarCharMax @varSQLSelectNewChanged
						Print (' Drop Table #AllRecords')
						Exec sp_PrintVarCharMax @varSQLDel
						End

						Drop Table #tmpColumns
						Drop Table #tmpIDFields
						Drop Table #AllRecords
					End
					Set @recordPosition = @recordPosition + 1
			End


			Set @varLogMsg = 'sp_BATL_Archive completed'
			Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
		End

		Else
		Begin
			Set @varLogMsg = 'Skip archive due to TestMode'
			Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
		End

	End Try
	Begin Catch

		If (@@TRANCOUNT>0 AND @IntPrintSQLOnly = 0) Rollback Transaction
		Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		-- Store the Error Message in the var 
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		--This will Raise the Error with the SP Name :: Error Message Set Above 
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
		/************************************************************************* 
		Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		*************************************************************************/ 
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
		RaisError(@varMessage, 16, 1) 

	End Catch
End

go
dba.stagetodbo
go
