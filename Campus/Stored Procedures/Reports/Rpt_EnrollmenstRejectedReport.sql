
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		EnrollmenstRejectedReport
CAMPUS VERSION:	4.5 
DATE CREATED:	[6/20/2002] 
AUTHOR: 	[JChospail]
DESCRIPTION:	The procedure will return all enrollments which are EOI/QLE rejected
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/19/2002	JChospail	Incorporate changes for version 4.5
				Added EmployersID and GroupID parameters to the stored procedure.
				Pay period cost is divided into pre tax and post tax depending on the TaxFlag
8/7/02		JChospail	event name should come from custom table
				should not filter out any event like annual enrollemnt. show records for all events
9/5/2002	JChospail	ttweb #2452
4/12/2003	sdarisipudi	Modified for Ver5.0 
8/31/2010	sdarisipudi	Functionality for no records found
***************************************************************************************************/

CREATE PROCEDURE stage.Rpt_EnrollmenstRejectedReport 
(@FromDate DateTime, @ToDate DateTime, @AdminID int, @EmployersID int, @GroupID int)

AS

Declare @REJECTED table(EmployeeName Varchar(110), SSN Varchar(11), Benefit Varchar(50), [Option] Varchar(255),Volume Float(8), PayPeriodCost Float(8), DateRejected DateTime, CoverageLevel varchar (50), RejectionReason Varchar(255),RequestType varchar (10), EmployerName varchar (50),EventName varchar(100) , Location varchar(50) )

DECLARE 	@ToDatePlusOne  DateTime

SET		@ToDatePlusOne = DATEADD(d,1,@ToDate)

SET NOCOUNT ON

--Insert All EOI rejects
INSERT INTO @REJECTED
SELECT P.LastName + ', ' + P.FirstName ,
	P.SSN,
	Products.ProductName ,
	Options.OptionName ,
	RC.Volume ,
	--RC.PayPeriodCost ,
	CASE RC.TaxFlag 
		WHEN '1' THEN RC.PayPeriodCostPre
		ELSE RC.PayPeriodCostPost END
	AS PayPeriodCost,
	RC.DataChangeDate ,
	OC.CoverageName ,
	RC.RejectionReason ,
	'EOI' ,
	Employers.Name	 ,
	--eeEvents.Eventname,
	EE.EmployersEventName AS Eventname,	
	EL.Name
FROM Persons P 
	INNER JOIN RejectedPendingPersCoverage RC ON P.PersonsID = RC.PersonsID
	INNER JOIN Products ON Products.ProductsID = RC.ProductsID
	INNER JOIN Options ON Options.OptionsID = RC.OptionsID
	INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
	INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
	INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
	--INNER JOIN eeEvents ON eeEvents.eeEventsID = RC.eeEventID
	INNER JOIN EmployersEvents EE ON EE.eeEventsID = RC.eeEventID -- 8/7/02
		AND EE.EmployersID = RC.EmployersID		
	LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.OptionsID = Options.OptionsID		
	AND OC.eeCoveragelevelsID = RC.eeCoverageLevelsID	
WHERE
	EA.AdministrationID = @AdminID
	--AND CONVERT(CHAR ,RC.DataChangeDate,101) >= CONVERT(CHAR ,@FromDate,101)
	--AND CONVERT(CHAR ,RC.DataChangeDate,101) <=CONVERT(CHAR, @ToDate,101) 	
	AND RC.DataChangeDate >= @FromDate -- 9/5/2002
	AND RC.DataChangeDate <= @ToDatePlusOne
	AND P.TerminationDate IS NULL
	--AND RC.eeEventID NOT IN (2,31) -- 8/7/02
	AND P.EmployersID = @EmployersID  -- restrict count to specific employer

--Insert All QLE rejects
INSERT INTO @REJECTED
SELECT P.LastName + ', ' + P.FirstName ,
	P.SSN,
	Products.ProductName ,
	Options.OptionName ,
	RC.Volume ,
	--RC.PayPeriodCost ,
	CASE RC.TaxFlag 
		WHEN '1' THEN RC.PayPeriodCostPre
		ELSE RC.PayPeriodCostPost END
	AS PayPeriodCost,
	RC.DataChangeDate ,
	OC.CoverageName ,
	RC.RejectionReason ,
	'QLE' ,
	Employers.Name	,
	--eeEvents.Eventname ,
	EE.EmployersEventName AS Eventname,	
	EL.Name
FROM Persons P 
	INNER JOIN RejectedAppPersonCoverage RC ON P.PersonsID = RC.PersonsID
	INNER JOIN Products ON Products.ProductsID = RC.ProductsID
	INNER JOIN Options ON Options.OptionsID = RC.OptionsID
	INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
	INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
	INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
	--INNER JOIN eeEvents ON eeEvents.eeEventsID = RC.eeEventID
	INNER JOIN EmployersEvents EE ON EE.eeEventsID = RC.eeEventID -- 8/7/02
		AND EE.EmployersID = RC.EmployersID			
	LEFT OUTER JOIN OptionsCoverageLevels OC ON OC.OptionsID = Options.OptionsID		
	AND OC.eeCoveragelevelsID = RC.eeCoverageLevelsID	
WHERE
	EA.AdministrationID = @AdminID
	--AND CONVERT(CHAR ,RC.DataChangeDate,101) >= CONVERT(CHAR ,@FromDate,101)
	--AND CONVERT(CHAR ,RC.DataChangeDate,101) <=CONVERT(CHAR, @ToDate,101) 	
	AND RC.DataChangeDate >= @FromDate --9/5/2002
	AND RC.DataChangeDate <= @ToDatePlusOne
	AND P.TerminationDate IS NULL
	--AND RC.eeEventID NOT IN (2,31) - 8/7/02
	AND P.EmployersID = @EmployersID -- restrict count to specific employer

SET NOCOUNT OFF

If (select count(*) from @REJECTED) = 0
	SELECT '' [EmployeeName],'' [SSN],'' [Benefit],'' [Option],'' [Volume],'' [PayPeriodCost],'' [DateRejected],'' [CoverageLevel],'' [RejectionReason],'' [RequestType],'No Records Found' [EmployerName],'' [EventName],'' [Location] 
else
	SELECT * FROM @REJECTED


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO




