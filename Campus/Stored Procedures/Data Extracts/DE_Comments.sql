--if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[DE_Comments]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
--drop procedure [dbo].[DE_Comments]
--GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

-- exec DBA.StageToDBO

/**************************************************************************************************
FOR:			DE_Comments
CAMPUS VERSION:	8.913 
DATE CREATED:	08/11/2008 
AUTHOR: 		Bobby Viall
DESCRIPTION:	TD8275
MODIFICATION HISTORY:
DATE:			MODIFIED BY:	DESCRIPTION:
01/09/2009		Bobby Viall		TD7455 - Added rejection comments from RejectedAppPersonCoverage, RejectedPendingPersCoverage,
										RejectedAppDependentCoverage, & RejectedNYPendingPersCoverage tables
7/8/2009		Carlis			QC 10055	- Adding EmployersID as a variable
___________________________________________________________________________________________________

***************************************************************************************************/

CREATE PROCEDURE [STAGE].[DE_Comments] 
	@EmployersID int,
	@AdminID int = 0,
	@LocationID int = 0, 
	@SSN varchar(15) = null, 
	@EENum varchar(50) = null, 
	@LastName varchar(50) = null, 
	@FirstName varchar(50) = null, 
	@BeginDate varchar(15) = null, 
	@EndDate varchar(15) = null

AS

--Begin Test Data
--	Declare @AdminID int,
--		@LocationID int, 
--		@SSN varchar(15), 
--		@EENum varchar(50), 
--		@LastName varchar(50), 
--		@FirstName varchar(50), 
--		@BeginDate varchar(15), 
--		@EndDate varchar(15)
--	SET @AdminID	= 2792
--	SET @BeginDate	= '1/1/2009'
--	SET @EndDate	= '1/31/2009'
--	SET @LastName	= ''
--	SET @FirstName	= ''
--	SET @EENum		= ''
--End Test Data

BEGIN

	DECLARE @SQLcmd nvarchar(4000)
	DECLARE @SelectFrom varchar(1900)
	DECLARE @Where varchar(2000)
	DECLARE @OrderBy varchar(100)

	CREATE TABLE #tmpComments ([Social Security Number] varchar(15), [Employee Number] varchar(50), [Employee Last Name] varchar(50), [Employee First Name] varchar(50), 
				[Employee Middle Name] varchar(15), [Employee Location] varchar(50), [Employee Class] varchar(50), [Person Status] varchar(40),
				[Employee Occupation Code] varchar(50), [Date Comment Entered] smalldatetime, [Comment Entered by] varchar(110), [Comment] varchar(500), RecordID int identity(1,1))

--	PersonsComment
	SET @SelectFrom = '
		INSERT INTO #tmpComments ([Social Security Number], [Employee Number], [Employee Last Name], [Employee First Name], 
				[Employee Middle Name], [Employee Location], [Employee Class], [Person Status],
				[Employee Occupation Code], [Date Comment Entered], [Comment Entered by], [Comment])
		SELECT	p.SSN as "Social Security Number", p.EmployeeID as "Employee Number", p.LastName as "Employee Last Name", p.FirstName as "Employee First Name", 
				p.MiddleName as "Employee Middle Name", el.[Name] as "Employee Location", c.ClassName as "Employee Class", ps.Description as "Person Status",
				p.OccupationCode as "Employee Occupation Code", pc.DataChangeDate as "Date Comment Entered", a.FirstName + '' '' + a.LastName as "Comment Entered by", pc.Comment
		FROM	Persons p
		INNER JOIN	PersonsComment pc
			ON	p.PersonsID				= pc.PersonsID
		INNER JOIN	Administration a
			ON	pc.AuditLogonID			= a.LogonID
		INNER JOIN	EmpLocationAdmin ela
			ON	p.EmployersLocationID	= ela.EmployersLocationID
			AND p.EmployersID			= ela.EmployersID
		INNER JOIN	EmployersLocation el
			ON	p.EmployersLocationID	= el.EmployersLocationID
			AND	p.EmployersID			= el.EmployersID
		INNER JOIN	Classes c
			ON	p.eeClassID				= c.eeClassID
			AND	p.EmployersID			= c.EmployersID
		INNER JOIN	eePersonStatus ps
			ON	p.eePersonStatusID		= ps.eePersonStatusID '

	SET @Where = '
		WHERE	ela.EmployersID	= ' + ltrim(@EmployersID) + ' and ela.AdministrationID	= ' + ltrim(@AdminID)

	If IsNull(@LocationID, '') != '' And @LocationID != 0
		SET @Where = @Where + ' AND	p.EmployersLocationID = ''' + LTrim(RTrim(@LocationID)) + ''''

	If IsNull(@BeginDate, '') != '' And IsNull(@EndDate, '') != ''
		SET @Where = @Where + ' AND	pc.DataChangeDate >= ''' + @BeginDate + ''' AND	pc.DataChangeDate < DateAdd(d , 1, ''' + @EndDate + ''')'

	If IsNull(@SSN, '') != '' And @SSN != '*'
		SET @Where = @Where + ' AND	p.SSN = ''' + LTrim(RTrim(@SSN)) + ''''

	If IsNull(@EENum, '') != '' And @EENum != '*'
		SET @Where = @Where + ' AND	p.EmployeeID = ''' + LTrim(RTrim(@EENum)) + ''''

	If IsNull(@LastName, '') != '' And @LastName != '*'
		SET @Where = @Where + ' AND	p.LastName LIKE ''' + LTrim(RTrim(@LastName)) + '%' + ''''

	If IsNull(@FirstName, '') != '' And @FirstName != '*'
		SET @Where = @Where + ' AND	p.FirstName LIKE ''' + LTrim(RTrim(@FirstName)) + '%' + ''''

	SET	@OrderBy = ' ORDER BY pc.DataChangeDate'

	SET		@SQLcmd = CAST(@SelectFrom + @Where + @OrderBy as nvarchar(4000))
	--Select	@SQLcmd
	EXEC	sp_executesql @SQLcmd

--	RejectedAppPersonCoverage
	SET @SelectFrom = '
		INSERT INTO #tmpComments ([Social Security Number], [Employee Number], [Employee Last Name], [Employee First Name], 
				[Employee Middle Name], [Employee Location], [Employee Class], [Person Status],
				[Employee Occupation Code], [Date Comment Entered], [Comment Entered by], [Comment])
		SELECT	p.SSN as "Social Security Number", p.EmployeeID as "Employee Number", p.LastName as "Employee Last Name", p.FirstName as "Employee First Name", 
				p.MiddleName as "Employee Middle Name", el.[Name] as "Employee Location", c.ClassName as "Employee Class", ps.Description as "Person Status",
				p.OccupationCode as "Employee Occupation Code", pc.DataChangeDate as "Date Comment Entered", a.FirstName + '' '' + a.LastName as "Comment Entered by", 
		CASE	
			WHEN pc.RejectionReason IS NULL THEN pc.ReasonText
			ELSE pc.RejectionReason
		END
		FROM	Persons p
		INNER JOIN	RejectedAppPersonCoverage pc
			ON	p.PersonsID				= pc.PersonsID
		INNER JOIN	Administration a
			ON	pc.AuditLogonID			= a.LogonID
		INNER JOIN	EmpLocationAdmin ela
			ON	p.EmployersLocationID	= ela.EmployersLocationID
			AND p.EmployersID			= ela.EmployersID
		INNER JOIN	EmployersLocation el
			ON	p.EmployersLocationID	= el.EmployersLocationID
			AND	p.EmployersID			= el.EmployersID
		INNER JOIN	Classes c
			ON	p.eeClassID				= c.eeClassID
			AND	p.EmployersID			= c.EmployersID
		INNER JOIN	eePersonStatus ps
			ON	p.eePersonStatusID		= ps.eePersonStatusID '

	SET	@OrderBy = ' ORDER BY pc.DataChangeDate, pc.AppPersonRecordID'

	SET		@SQLcmd = CAST(@SelectFrom + @Where + @OrderBy as nvarchar(4000))
	--	Select	@SQLcmd
	EXEC	sp_executesql @SQLcmd

--	RejectedPendingPersCoverage
	SET @SelectFrom = '
		INSERT INTO #tmpComments ([Social Security Number], [Employee Number], [Employee Last Name], [Employee First Name], 
				[Employee Middle Name], [Employee Location], [Employee Class], [Person Status],
				[Employee Occupation Code], [Date Comment Entered], [Comment Entered by], [Comment])
		SELECT	p.SSN as "Social Security Number", p.EmployeeID as "Employee Number", p.LastName as "Employee Last Name", p.FirstName as "Employee First Name", 
				p.MiddleName as "Employee Middle Name", el.[Name] as "Employee Location", c.ClassName as "Employee Class", ps.Description as "Person Status",
				p.OccupationCode as "Employee Occupation Code", pc.DataChangeDate as "Date Comment Entered", a.FirstName + '' '' + a.LastName as "Comment Entered by", 
		CASE	
			WHEN pc.RejectionReason IS NULL THEN pc.ReasonText
			ELSE pc.RejectionReason
		END
		FROM	Persons p
		INNER JOIN	RejectedPendingPersCoverage pc
			ON	p.PersonsID				= pc.PersonsID
		INNER JOIN	Administration a
			ON	pc.AuditLogonID			= a.LogonID
		INNER JOIN	EmpLocationAdmin ela
			ON	p.EmployersLocationID	= ela.EmployersLocationID
			AND p.EmployersID			= ela.EmployersID
		INNER JOIN	EmployersLocation el
			ON	p.EmployersLocationID	= el.EmployersLocationID
			AND	p.EmployersID			= el.EmployersID
		INNER JOIN	Classes c
			ON	p.eeClassID				= c.eeClassID
			AND	p.EmployersID			= c.EmployersID
		INNER JOIN	eePersonStatus ps
			ON	p.eePersonStatusID		= ps.eePersonStatusID '

	SET	@OrderBy = ' ORDER BY pc.DataChangeDate, pc.PendingPersRecordID'

	SET		@SQLcmd = CAST(@SelectFrom + @Where + @OrderBy as nvarchar(4000))
	--	Select	@SQLcmd
	EXEC	sp_executesql @SQLcmd

--	RejectedAppDependentCoverage
	SET @SelectFrom = '
		INSERT INTO #tmpComments ([Social Security Number], [Employee Number], [Employee Last Name], [Employee First Name], 
				[Employee Middle Name], [Employee Location], [Employee Class], [Person Status],
				[Employee Occupation Code], [Date Comment Entered], [Comment Entered by], [Comment])
		SELECT	p.SSN as "Social Security Number", p.EmployeeID as "Employee Number", p.LastName as "Employee Last Name", p.FirstName as "Employee First Name", 
				p.MiddleName as "Employee Middle Name", el.[Name] as "Employee Location", c.ClassName as "Employee Class", ps.Description as "Person Status",
				p.OccupationCode as "Employee Occupation Code", pc.DataChangeDate as "Date Comment Entered", a.FirstName + '' '' + a.LastName as "Comment Entered by", 
		CASE	
			WHEN pc.RejectionReason IS NULL THEN pc.ReasonText
			ELSE pc.RejectionReason
		END
		FROM	Persons p
		INNER JOIN Dependents d
			ON	p.PersonsID				= d.PersonsID
		INNER JOIN	RejectedAppDependentCoverage pc
			ON	pc.DependentsID			= d.DependentsID
		INNER JOIN	Administration a
			ON	pc.AuditLogonID			= a.LogonID
		INNER JOIN	EmpLocationAdmin ela
			ON	p.EmployersLocationID	= ela.EmployersLocationID
			AND p.EmployersID			= ela.EmployersID
		INNER JOIN	EmployersLocation el
			ON	p.EmployersLocationID	= el.EmployersLocationID
			AND	p.EmployersID			= el.EmployersID
		INNER JOIN	Classes c
			ON	p.eeClassID				= c.eeClassID
			AND	p.EmployersID			= c.EmployersID
		INNER JOIN	eePersonStatus ps
			ON	p.eePersonStatusID		= ps.eePersonStatusID '

	SET	@OrderBy = ' ORDER BY pc.DataChangeDate, pc.AppDepRecordID'

	SET		@SQLcmd = CAST(@SelectFrom + @Where + @OrderBy as nvarchar(4000))
	--	Select	@SQLcmd
	EXEC	sp_executesql @SQLcmd

--	RejectedNYPendingPersCoverage
	SET @SelectFrom = '
		INSERT INTO #tmpComments ([Social Security Number], [Employee Number], [Employee Last Name], [Employee First Name], 
				[Employee Middle Name], [Employee Location], [Employee Class], [Person Status],
				[Employee Occupation Code], [Date Comment Entered], [Comment Entered by], [Comment])
		SELECT	p.SSN as "Social Security Number", p.EmployeeID as "Employee Number", p.LastName as "Employee Last Name", p.FirstName as "Employee First Name", 
				p.MiddleName as "Employee Middle Name", el.[Name] as "Employee Location", c.ClassName as "Employee Class", ps.Description as "Person Status",
				p.OccupationCode as "Employee Occupation Code", pc.DataChangeDate as "Date Comment Entered", a.FirstName + '' '' + a.LastName as "Comment Entered by", 
		CASE	
			WHEN pc.RejectionReason IS NULL THEN pc.ReasonText
			ELSE pc.RejectionReason
		END
		FROM	Persons p
		INNER JOIN	RejectedNYPendingPersCoverage pc
			ON	p.PersonsID				= pc.PersonsID
		INNER JOIN	Administration a
			ON	pc.AuditLogonID			= a.LogonID
		INNER JOIN	EmpLocationAdmin ela
			ON	p.EmployersLocationID	= ela.EmployersLocationID
			AND p.EmployersID			= ela.EmployersID
		INNER JOIN	EmployersLocation el
			ON	p.EmployersLocationID	= el.EmployersLocationID
			AND	p.EmployersID			= el.EmployersID
		INNER JOIN	Classes c
			ON	p.eeClassID				= c.eeClassID
			AND	p.EmployersID			= c.EmployersID
		INNER JOIN	eePersonStatus ps
			ON	p.eePersonStatusID		= ps.eePersonStatusID '

	SET	@OrderBy = ' ORDER BY pc.DataChangeDate, pc.PersonsCoverageID'

	SET		@SQLcmd = CAST(@SelectFrom + @Where + @OrderBy as nvarchar(4000))
	--	Select	@SQLcmd
	EXEC	sp_executesql @SQLcmd
	

	SELECT	[Social Security Number], [Employee Number], [Employee Last Name], [Employee First Name], 
			[Employee Middle Name], [Employee Location], [Employee Class], [Person Status],
			[Employee Occupation Code], [Date Comment Entered], [Comment Entered by], [Comment] 
	FROM	#tmpComments 
	ORDER BY [Date Comment Entered] DESC


	DROP TABLE #tmpComments
END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

