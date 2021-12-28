CREATE PROC [stage].[sp_kb_search_articles]
(
	@vcSearchText varchar(8000),
	@intArticleTypeId int = NULL,
	@intSubjectId int = NULL,
	@vcCreateLogonID varchar(100) = NULL,
	@vcTags varchar(8000) = NULL
)

AS

/*************************************************************************
Purpose :	Find kb articles based on search criteria passed in
Inputs	:	vcSearchText		- text to search for
			intArticleTypeId	- KbArticleType.ArticleTypeId to filter on
			intSubjectId		- KbSubject.SubjectId to filter on
			vcCreateLogonID		- KbUser.UserLogonId to filter on
			vcTags				- comma separated list of tags to search on
Returns	:	KbArticle record
Created	:	01/16/2013
History	:	

*************************************************************************/

/*
DECLARE @vcSearchText varchar(8000) = ''''
DECLARE @intArticleTypeId INT
DECLARE @intSubjectId INT = 1
DECLARE @vcCreateLogonID varchar(100)
DECLARE @vcTags varchar(8000)
*/

--Set multipliers
DECLARE @intWordMatchMultiplier INT = 1
DECLARE @intTitleWordMatchMultiplier INT = 2
DECLARE @intTagMatchMultiplier INT = 2

--No search text or tags passed in
IF ((@intArticleTypeId IS NOT NULL OR @intSubjectId IS NOT NULL OR @vcCreateLogonID IS NOT NULL)
	AND @vcSearchText IS NULL
	AND @vcTags IS NULL )
BEGIN
	SELECT
		kba.ArticleId,
		ArticleTypeId,
		SubjectId,
		Title,
		IsPublic,
		IsDeleted,
		CreateLogonID,
		CreateDate,
		UpdateLogonID,
		UpdateDate,
		ISNULL(Views, 0) as Views,
		ISNULL(Favorited, 0) as Favorited,
		ISNULL(Rating, 0) as Rating,
		ISNULL(STUFF(( SELECT DISTINCT ',' + T.Tag
		FROM KbArticleTag T
		WHERE T.ArticleId = kba.ArticleId				
		FOR XML PATH('')), 1, 1, ''), '') as Tags
		
	FROM KbArticle kba	
		LEFT JOIN
		(	
			SELECT ArticleID, COUNT(*) as Views
			FROM KbArticleVisit
			GROUP BY ArticleId
		) v
			ON kba.ArticleId = v.ArticleId
					
		LEFT JOIN
		(
			SELECT ArticleID, SUM(CONVERT(INT, Favorite)) as Favorited, SUM(CONVERT(INT, Useful)) as Rating
			FROM KbArticleRating
			GROUP BY ArticleId
		) r
			ON kba.ArticleId = r.ArticleId

	WHERE (@intArticleTypeId IS NULL OR @intArticleTypeId = ArticleTypeId)
		AND (@intSubjectId IS NULL OR @intSubjectId = SubjectId)
		AND (LEN(ISNULL(@vcCreateLogonID,'')) = 0 OR @vcCreateLogonID = CreateLogonID)
	ORDER BY CreateDate DESC
END
ELSE
BEGIN
	--Populate Table of SearchWords
	DECLARE @searchWords TABLE
	(
		SearchWord varchar(100)
	)
	
	INSERT INTO @searchWords
	SELECT * FROM
	(
		SELECT DISTINCT LTRIM(RTRIM(Item)) AS i
		FROM DelimitedSplit8K(@vcSearchText, ' ')
		WHERE DATALENGTH(Item) > 0
	) y
	WHERE i NOT IN (SELECT Word FROM KbStopWord)

	--Populate Table of Tags
	DECLARE @tags TABLE
	(
		Tag varchar(50)
	)
	
	INSERT INTO @tags
	SELECT DISTINCT LTRIM(RTRIM(Item))
	FROM DelimitedSplit8K(@vcTags, ',')
	WHERE DATALENGTH(Item) > 0

	
	SELECT
		kba.ArticleId,
		ArticleTypeId,
		SubjectId,
		Title,
		IsPublic,
		IsDeleted,
		CreateLogonID,
		CreateDate,
		UpdateLogonID,
		UpdateDate,
		ISNULL(Views, 0) as Views,
		ISNULL(Favorited, 0) as Favorited,
		ISNULL(Rating, 0) as Rating,
		ISNULL(STUFF(
		(	
			SELECT DISTINCT ',' + T.Tag
			FROM KbArticleTag T
			WHERE T.ArticleId = kba.ArticleId
			FOR XML PATH('')
		), 1, 1, ''), '') as Tags,
		(ISNULL(title.Hits, 0) * @intTitleWordMatchMultiplier) +
		(ISNULL(tag.Hits, 0) * @intTagMatchMultiplier) +
		(ISNULL(word.Hits, 0) * @intWordMatchMultiplier) as TotalHits
	FROM KbArticle kba
		LEFT JOIN
		(
			--Title Search
			SELECT kba.ArticleID, ( SELECT COUNT(DISTINCT LTRIM(RTRIM(Item)))
									FROM DelimitedSplit8K(Kba.Title, ' ')
									WHERE Item IN (SELECT SearchWord FROM @searchWords)) as Hits
			FROM KbArticle kba
		) title
			ON kba.ArticleId = title.ArticleId
	
		LEFT JOIN
		(
			--Word Search
			SELECT kaw.ArticleId, SUM(CASE WHEN sw.SearchWord IS NULL THEN 0 ELSE 1 END) AS Hits
			FROM KbArticleWord kaw
				INNER JOIN @searchWords sw
					ON kaw.Word = sw.SearchWord
			GROUP BY kaw.ArticleId
		) word
			ON kba.ArticleId = word.ArticleId
	
		LEFT JOIN
		(
			--Tag Search
			SELECT kat.ArticleID, COUNT(*) as Hits
			FROM KbArticleTag kat
				INNER JOIN @tags t
					ON kat.Tag = t.Tag
			GROUP BY kat.ArticleId
		) tag
			ON kba.ArticleId = tag.ArticleId
	
		LEFT JOIN
		(	
			SELECT ArticleID, COUNT(*) as Views
			FROM KbArticleVisit
			GROUP BY ArticleId
		) v
			ON kba.ArticleId = v.ArticleId
					
		LEFT JOIN
		(
			SELECT ArticleID, SUM(CONVERT(INT, Favorite)) as Favorited, SUM(CONVERT(INT, Useful)) as Rating
			FROM KbArticleRating
			GROUP BY ArticleId
		) r
			ON kba.ArticleId = r.ArticleId
			
	WHERE (@intArticleTypeId IS NULL OR @intArticleTypeId = ArticleTypeId)
		AND (@intSubjectId IS NULL OR @intSubjectId = SubjectId)
		AND (LEN(ISNULL(@vcCreateLogonID,'')) = 0 OR @vcCreateLogonID = CreateLogonID)
		AND (ISNULL(title.Hits, 0) + ISNULL(tag.Hits, 0) + ISNULL(word.Hits, 0)) > 0
		AND IsDeleted = 0
		AND IsPublic = 1
	ORDER BY TotalHits DESC, CreateDate DESC
END

GO

EXEC DBA.StageToDBO

GO